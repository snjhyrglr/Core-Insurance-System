class Accounting::DisbursementsController < ApplicationController
  require 'csv'

  # Technical Debts:
  # Exceptions for disbursements
  # TODO: Refactor this controller to use a service object or a presenter for better separation of concerns.
  # TODO: Add error handling for CSV reading and parsing.
  # TODO: Migration of Database

  def index
    # Get disbursements without DISTINCT to avoid MySQL ORDER BY issue
    # Sort by date from latest to oldest
    @disbursements = Accounting::Check.disbursements.includes(:general_ledgers).order(date_voucher: :desc)

    # Get all unique accountable accounts from disbursements
    accountable_accounts = @disbursements.joins(:general_ledgers)
                                        .where(general_ledgers: { ledger_type: :debit })
                                        .where.not(general_ledgers: { accountable_type: [nil, ""] })
                                        .pluck('general_ledgers.accountable_id')
                                        .compact
                                        .uniq

    # Calculate total transaction amount for each account
    account_transaction_amounts = accountable_accounts.each_with_object({}) do |account_id, amounts|
      amounts[account_id] = @disbursements.joins(:general_ledgers)
                                        .where(general_ledgers: { accountable_id: account_id, ledger_type: :debit })
                                        .sum('general_ledgers.amount')
    end

    # Group accounts by parent code and sum their transaction amounts
    parent_account_totals = {}
    accountable_accounts.each do |account_id|
      account = Treasury::Account.find(account_id)
      parent_code = account.ref_parent_code
      next unless parent_code.present?

      parent_account_totals[parent_code] ||= 0
      parent_account_totals[parent_code] += account_transaction_amounts[account_id]
    end

    # Sort parent accounts by total transaction amount (descending) and get the top 10
    top_10_parent_codes = parent_account_totals.sort_by { |_, amount| -amount }.first(10).map(&:first)

    # Get all accounts that belong to the top 10 parent codes
    top_10_accounts = accountable_accounts.select do |account_id|
      account = Treasury::Account.find(account_id)
      top_10_parent_codes.include?(account.ref_parent_code)
    end

    # Get the remaining accounts (Sundry) - those not in top 10 parent codes
    sundry_accounts = accountable_accounts - top_10_accounts

    # Initialize 11 buckets (A1–A10 + Sundry)
    @account_buckets = Array.new(11) { [] }

    # Populate buckets 0-9 with accounts from top 10 parent codes
    # Each bucket gets accounts from one parent code (sorted by amount)
    top_10_parent_codes.each_with_index do |parent_code, index|
      parent_accounts = top_10_accounts.select do |account_id|
        account = Treasury::Account.find(account_id)
        account.ref_parent_code == parent_code
      end

      # Sort child accounts within this bucket by their individual transaction amounts (highest first)
      sorted_parent_accounts = parent_accounts.sort_by do |account_id|
        -account_transaction_amounts[account_id]  # Negative for descending order
      end

      @account_buckets[index] = sorted_parent_accounts
    end

    # Populate bucket 10 (Sundry) with all remaining accounts
    # Sort sundry accounts by their individual transaction amounts (highest first)
    sorted_sundry_accounts = sundry_accounts.sort_by do |account_id|
      -account_transaction_amounts[account_id]  # Negative for descending order
    end
    @account_buckets[10] = sorted_sundry_accounts

    # Get account details for display
    @top_10_account_details = Treasury::Account.where(id: top_10_accounts)
                                              .index_by(&:id)
                                              .transform_values { |account| {
                                                code: account.code,
                                                name: account.name,
                                                ref_code: account.ref_code,
                                                ref_parent_code: account.ref_parent_code,
                                                total_amount: account_transaction_amounts[account.id]
                                              } }

    @sundry_account_details = Treasury::Account.where(id: sundry_accounts)
                                             .index_by(&:id)
                                             .transform_values { |account| {
                                               code: account.code,
                                               name: account.name,
                                               ref_code: account.ref_code,
                                               ref_parent_code: account.ref_parent_code,
                                               total_amount: account_transaction_amounts[account.id]
                                             } }

    # Get parent account details for display (sorted by amount) - store in array to maintain order
    @top_10_parent_details_ordered = top_10_parent_codes.map do |parent_code|
      account = Treasury::Account.find_by(ref_code: parent_code)
      {
        ref_code: parent_code,
        name: account&.name || parent_code,
        total_amount: parent_account_totals[parent_code]
      }
    end

    # Also keep the hash version for backward compatibility
    @top_10_parent_details = Treasury::Account.where(ref_code: top_10_parent_codes)
                                             .index_by(&:ref_code)
                                             .transform_values { |account| {
                                               code: account.ref_code,
                                               name: account.name,
                                               total_amount: parent_account_totals[account.ref_parent_code]
                                             } }

    # Calculate column totals for the view
    @column_totals = Array.new(11, 0)

    # Calculate totals for buckets 0-9 (top 10 parent accounts)
    10.times do |i|
      @column_totals[i] = @account_buckets[i].sum { |account_id| account_transaction_amounts[account_id] }
    end

    # Calculate total for bucket 10 (Sundry)
    @column_totals[10] = sundry_accounts.sum { |account_id| account_transaction_amounts[account_id] }

    # Count accounts in each bucket
    @account_counts = @account_buckets.map(&:count)

    # Summary statistics
    @total_accounts = accountable_accounts.count
    @top_10_parent_total_amount = top_10_parent_codes.sum { |parent_code| parent_account_totals[parent_code] }
    @sundry_total_amount = sundry_accounts.sum { |account_id| account_transaction_amounts[account_id] }
  end


  # This method is for testing purposes only
  def test_data
    disbursement_path = Rails.root.join("app/assets/files/combined_disbursement_journal.csv")
    debit_accounts_path = Rails.root.join("app/assets/files/enriched_debit_accounts_with_parent_names.csv")

    @raw_data = CSV.read(disbursement_path, headers: true)

    result = DisbursementJournalExceptions.apply(@raw_data)

    @filtered_data = result[:data] || []
    @excluded_refs = result[:excluded_refs] || []

    # Select the actual rows that match the excluded refs
    @excluded_rows = @raw_data.select { |row| @excluded_refs.include?(row['Reference']) }
  end


end
