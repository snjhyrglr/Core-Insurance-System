class ForReceiptsDatatable < AjaxDatatablesRails::ActiveRecord

  def view_columns
    @view_columns ||= {
      or_no: { source: "Treasury::CashierEntry.or_no", cond: :eq },
      or_date: { source: "Treasury::CashierEntry.or_date", cond: :date_range },
      amount: { source: "Treasury::CashierEntry.amount" },
      particulars: { source: "Treasury::CashierEntry.particulars" }
    }
  end

  def data
    records.map do |record|
      {
        or_no: record.or_no,
        or_date: record.or_date.strftime("%A, %B %d, %Y"),
        amount: ActionController::Base.helpers.number_to_currency(record.amount, unit: "₱", precision: 2, delimiter: ","),
        particulars: record.particulars
      }
    end
  end

  def get_raw_records
    agent = options[:current_user].userable # ✅ Use options[:current_user] instead of current_user
    region = options[:session][:region] # ✅ Use options[:session] to access session variables
    year = options[:session][:selected_year]

    agreements = agent.agreements
                      .joins(:cooperative, :targets)
                      .where(agent: agent)
                      .where(cooperatives: { geo_region_id: region })
                      .distinct

    Treasury::CashierEntry.total_life_collection_receipts_pending(agreements, year)
  end

end
