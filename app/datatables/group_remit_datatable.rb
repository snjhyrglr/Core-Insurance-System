class GroupRemitDatatable < AjaxDatatablesRails::ActiveRecord
  def view_columns
    @view_columns ||= {
      name: { source: "GroupRemit.name", cond: :like },
      cooperative_name: { source: "Cooperative.name", cond: :like },
      premium: { source: "GroupRemit.premium", cond: :eq },
      status: { source: "GroupRemit.status", cond: :eq },
      member_count: { source: "GroupRemit.member_count", cond: :eq },
      processed_at: { source: "GroupRemit.created_at", cond: :date_range }
    }
  end

  def data
    records.map do |record|
      {
        name: record.name,
        cooperative_name: record.agreement.cooperative.name,
        premium: format_currency(record),
        status: record.status.humanize,
        member_count: record.batches.count,
        processed_at: record.created_at.strftime("%B %d, %Y")
      }
    end
  end

  def get_raw_records
    agent = options[:current_user].userable
    agreements = agent.agreements
  
    paid_remit_ids = Treasury::CashierEntry.gyrt_payments(agreements).pluck(:entriable_id)
  
    base_scope = GroupRemit.joins(agreement: :cooperative)
                           .where.not(status: "paid")
                           .or(GroupRemit.where(id: paid_remit_ids))
                           .where(agreement: agreements)
                           .where("YEAR(group_remits.created_at) = ?", 2025)
  
    Rails.logger.debug "Generated SQL: #{base_scope.to_sql}"
    Rails.logger.debug "Query Result: #{base_scope.to_a.inspect}"
  
    base_scope.remittances
  
  end
  

  private

  def format_currency(record)
    agent = options[:current_user].userable
    agreements = agent.agreements

    paid_remit_ids = Treasury::CashierEntry.gyrt_payments(agreements).pluck(:entriable_id)
    paid_premiums = Treasury::CashierEntry.joins(:payment_receipts)
                    .where(entriable_id: paid_remit_ids)
                    .group(:entriable_id)
                    .sum("payment_receipts.amount")

    amount = if record.status == "paid"
               paid_premiums[record.id] || 0
             else
               record.batches.loaded? ? record.batches.map(&:premium).sum : record.batches.sum(:premium)
             end

    ApplicationController.helpers.number_to_currency(amount, unit: "₱", precision: 2, delimiter: ",")
  end
  
end


