class Accounting::DisbursementsController < ApplicationController
  require 'csv'

  # Technical Debts:
  # Exceptions for disbursements
  # TODO: Refactor this controller to use a service object or a presenter for better separation of concerns.
  # TODO: Add error handling for CSV reading and parsing.
  # TODO: Migration of Database

  def index
    # disbursement_path = Rails.root.join("app/assets/files/combined_disbursement_journal.csv")
    # debit_accounts_path = Rails.root.join("app/assets/files/enriched_debit_accounts_with_parent_names.csv")

    # raw_data = CSV.read(disbursement_path, headers: true)
    # result = DisbursementJournalExceptions.apply(raw_data)

    # filtered_data = result[:data]

    # debit_data = CSV.read(debit_accounts_path, headers: true)

    # # Create map from code to account name
    # @debit_code_to_name = debit_data.each_with_object({}) do |row, hash|
    #   hash[row["DebitCode"]] = row["DebitAccountName"]
    # end

    # debit_codes = debit_data['DebitCode'].uniq.compact

    # # Initialize 11 buckets (A1–A10 + Sundry)
    # @account_buckets = Array.new(11) { [] }

    # # Shuffle and distribute codes across all 11 buckets
    # debit_codes.shuffle.each_with_index do |code, idx|
    #   bucket_index = idx % 11  # indexes 0–10 (last is Sundry)
    #   @account_buckets[bucket_index] << code
    # end

    # @account_counts = @account_buckets.map(&:count)

    # # Group transactions by Reference
    # @grouped_vouchers = filtered_data.group_by { |row| row["Reference"] }.map do |reference, rows|
    #   {
    #     reference: reference,
    #     date: rows.first["TransactionDate"],
    #     entry_type: rows.first["EntryType"],
    #     payee: rows.first["Payee"],
    #     credit_accounts: rows.map do |row|
    #       {
    #         code: row["CreditCode"],
    #         amount: row["Credit"].to_d,
    #         name: row["CreditAccountName"]
    #       }
    #     end,
    #     debit_entries: rows.map do |row|
    #       {
    #         code: row["DebitCode"],
    #         amount: row["Debit"].to_d,
    #         name: row["DebitAccountName"] # Also include name directly from raw_data
    #       }
    #     end
    #   }
    # end

    @disbursements = Accounting::Voucher.disbursements.order(:date_voucher)
    # Initialize 11 buckets (A1–A10 + Sundry)
    @account_buckets = Array.new(11) { [] }
    @sundry_accounts = @account_buckets.last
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
