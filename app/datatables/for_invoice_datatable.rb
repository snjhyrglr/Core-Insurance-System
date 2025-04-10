class ForInvoiceDatatable < AjaxDatatablesRails::ActiveRecord
  def view_columns
    @view_columns ||= {
      remittance_name: { source: "GroupRemit.name", cond: :like },
      created_at: { source: "LifeInvoiceRequest.created_at", cond: :date_range },
      cooperative_name: { source: "Cooperative.name", cond: :like },
      processor_name: { source: "Employee.first_name", cond: :like },
      premium: { source: "GroupRemit.gross_premium" } # Directly access gross_premium from group_remits
    }
  end

  def data
    records.map do |record|
      remittance = record.invoicable.group_remit
      processor = record.invoicable.processor
      premium = remittance.gross_premium # Access the gross_premium from group_remits directly
  
      {
        remittance_name: remittance.name,
        created_at: record.created_at.strftime("%m-%d-%y"),
        cooperative_name: remittance.agreement.cooperative.name,
        processor_name: processor.initials_name,
        premium: ActionController::Base.helpers.number_to_currency(premium, unit: "₱", precision: 2, delimiter: ","),

      }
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

    base_scope = LifeInvoiceRequest.latest_per_group_remit
                      .joins("INNER JOIN process_coverages ON process_coverages.id = life_invoice_requests.invoicable_id 
                              AND life_invoice_requests.invoicable_type = 'ProcessCoverage'")
                      .joins("INNER JOIN group_remits ON group_remits.id = process_coverages.group_remit_id") # Directly join group_remits
                      .joins("INNER JOIN agreements ON agreements.id = group_remits.agreement_id")
                      .joins("INNER JOIN cooperatives ON cooperatives.id = agreements.cooperative_id")
                      .joins("INNER JOIN employees ON employees.id = process_coverages.processor_id") # Ensure Users is joined
                      .where(agreements: { id: agreements.select(:id) })


                      if params[:start_date].present? && params[:end_date].present?
                        start_date = Date.parse(params[:start_date]) rescue nil
                        end_date = Date.parse(params[:end_date]) rescue nil
                        
                        if start_date && end_date
                          base_scope = base_scope.where(created_at: start_date.beginning_of_day..end_date.end_of_day)
                        end
                      end
                                       
                  
    # Apply search filter
    if params[:search].present? && params[:search][:value].present?
      search_value = "%#{params[:search][:value]}%"
      
      base_scope = base_scope.where(
        "group_remits.name LIKE :search OR 
         cooperatives.name LIKE :search",
        search: search_value
      )
    end

    base_scope
  end
end
