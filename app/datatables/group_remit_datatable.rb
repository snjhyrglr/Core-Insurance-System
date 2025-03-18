class GroupRemitDatatable < AjaxDatatablesRails::ActiveRecord
  def view_columns
    @view_columns ||= {
      name: { source: "GroupRemit.name", cond: :like },
      cooperative_name: { source: "Cooperative.name", cond: :like },
      premium: { source: "premium", cond: :eq }, # No need for casting, it's already numeric
      status: { source: "GroupRemit.status", cond: :eq },
      member_count: { source: "member_count", cond: :eq },
      processed_at: { source: "GroupRemit.created_at", cond: :date_range }
    }
    
    
    

  end
  
  def data
    records.map do |record|
      {
        name: record.name,
        cooperative_name: record.agreement.cooperative.name,
        premium: calculate_premium(record), # Compute premium instead of fetching total_premium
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

  base_scope = GroupRemit
  .joins(agreement: :cooperative)
  .left_joins(:batches)
  .where.not(status: "paid")
  .or(GroupRemit.where(id: paid_remit_ids))
  .where(agreement: agreements)
  .where("YEAR(group_remits.created_at) = ?", 2025)
  .select("group_remits.*, 
          COUNT(batches.id) AS member_count,
          COALESCE(SUM(batches.premium), 0) AS premium") # Ensure premium is numeric
  .group("group_remits.id") 

base_scope.remittances

end


  private

  def calculate_premium(record)
    if record.status == "paid"
      Treasury::CashierEntry.joins(:payment_receipts)
        .where(entriable_id: record.id)
        .sum("payment_receipts.amount")
    else
      record.batches.sum(:premium) # Raw sum of premiums
    end
  end
end
