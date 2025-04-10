class ForReceiptsDatatable < AjaxDatatablesRails::ActiveRecord

  def view_columns
    @view_columns ||= {
      coop_name: { source: "Cooperative.name", cond: :like }, # ✅ Correct table reference
      remittance_name: { source: "GroupRemit.name", cond: :like },
      or_no: { source: "Treasury::CashierEntry.or_no", cond: :eq },
      or_date: { source: "Treasury::CashierEntry.or_date", cond: :date_range },
      amount: { source: "Treasury::CashierEntry.amount" },
      agent_com: {source: "Treasury::CashierEntry.agent_com"}    }
  end

  def data
    records.map do |record|
      {
        coop_name: record.try(:coop_name), # ✅ Ensuring safety with `try`
        remittance_name: record.try(:remittance_name) || "N/A",
        or_no: record.or_no,
        or_date: record.or_date.strftime("%m-%d-%y"),
        amount: ActionController::Base.helpers.number_to_currency(record.amount, unit: "₱", precision: 2, delimiter: ","),
        agent_com: ActionController::Base.helpers.number_to_currency(record.agent_com, unit: "₱", precision: 2, delimiter: ",")      }
    end
  end

  def get_raw_records
    agent = options[:current_user].userable
    region = options[:session][:region]
    year = options[:session][:selected_year]

    agreements = agent.agreements
                      .joins(:cooperative, :targets)
                      .where(agent: agent)
                      .where(cooperatives: { geo_region_id: region })
                      .distinct

    base_scope = Treasury::CashierEntry
                   .total_life_collection_receipts_pending(agreements, year)
                   .joins("INNER JOIN group_remits
                           ON treasury_cashier_entries.entriable_id = group_remits.id")
                   .joins("INNER JOIN agreements 
                           ON group_remits.agreement_id = agreements.id")
                   .joins("INNER JOIN cooperatives 
                           ON agreements.cooperative_id = cooperatives.id")
                   .select("treasury_cashier_entries.*, 
                            group_remits.name AS remittance_name, 
                            cooperatives.name AS coop_name") # ✅ Correct alias for cooperative name


     if params[:start_date].present? && params[:end_date].present?
      start_date = Date.parse(params[:start_date]) rescue nil
      end_date = Date.parse(params[:end_date]) rescue nil
      
      if start_date && end_date
        base_scope = base_scope.where(or_date: start_date.beginning_of_day..end_date.end_of_day)
      end
    end

    if params[:search].present? && params[:search][:value].present?
      search_value = "%#{params[:search][:value]}%"

      base_scope = base_scope.where(
        "group_remits.name LIKE :search OR 
        treasury_cashier_entries.or_no LIKE :search OR
         cooperatives.name LIKE :search",
        search: search_value
      )
    end

   

    base_scope
  end

end
