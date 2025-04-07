class CollectionReceiptsDatatable < AjaxDatatablesRails::ActiveRecord
  def view_columns
    @view_columns ||= {
      remittance_name: { source: "GroupRemit.name", cond: :like, orderable: true }, # ✅ Use correct model name
      receipt_no: { source: "PaymentReceipt.receipt_no", cond: :like, orderable: true },
      invoice_no: {source: "Treasury::CashierEntry.or_no", cond: :like, orderable: true},
      receipt_date: { source: "PaymentReceipt.receipt_date", cond: :date_range, orderable: true }, # ✅ Use correct model name
      amount: { source: "Treasury::CashierEntry.amount", orderable: true },
      agent_sf: {source: "Treasury::CashierEntry.agent_com", orderable: true},
      particulars: { source: "Treasury::CashierEntry.particulars", orderable: false },
      payor: { source: "PaymentReceipt.payor", orderable: true }
    }
  end
  
  
  


  def data
    records.map do |record|
      first_payment_receipt = record.payment_receipts.first
      {
        remittance_name: record.remittance_name || "N/A", # ✅ Directly from SQL selection
        receipt_no: first_payment_receipt.receipt_no,
        invoice_no: record.or_no,
        receipt_date: first_payment_receipt.receipt_date,
        amount: ActionController::Base.helpers.number_to_currency(record.amount, unit: "₱", precision: 2, delimiter: ","),
        agent_sf: ActionController::Base.helpers.number_to_currency(record.agent_com, unit: "₱", precision: 2, delimiter: ","),
        particulars: record.particulars,
        payor: first_payment_receipt.payor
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

  base_scope = Treasury::CashierEntry
               .total_life_collection_receipts(agreements, year)
               .joins(agreement: :cooperative)
               .joins("INNER JOIN group_remits ON treasury_cashier_entries.entriable_id = group_remits.id")
               .joins(:payment_receipts)
               .select(
                 "treasury_cashier_entries.*, 
                 treasury_cashier_entries.amount as premium,
                 treasury_cashier_entries.agent_com as agent_sf,
                 treasury_cashier_entries.or_no as or_no,
                  group_remits.name AS remittance_name, 
                  payment_receipts.receipt_no AS receipt_no, 
                  payment_receipts.receipt_date AS receipt_date, 
                  payment_receipts.payor AS payor"
               )
               
                     # Date Range Filter
                  if params[:start_date].present? && params[:end_date].present?
                    start_date = Date.parse(params[:start_date]) rescue nil
                    end_date = Date.parse(params[:end_date]) rescue nil
            
                    if start_date && end_date
                      base_scope = base_scope.where(payment_receipts: { receipt_date: start_date.beginning_of_day..end_date.end_of_day })
                    end
                end                  
               

               if params[:search].present? && params[:search][:value].present?
                search_value = "%#{params[:search][:value]}%"
          
                base_scope = base_scope.where(
                  "group_remits.name LIKE :search OR 
                   payment_receipts.receipt_no LIKE :search OR
                   payment_receipts.payor LIKE :search",
                  search: search_value
                )
              end
              
              

              if params[:order].present?
                column_index = params.dig("order", "0", "column").to_i
                order_dir = params.dig("order", "0", "dir") == "desc" ? "DESC" : "ASC"
                column_key = view_columns.keys[column_index] # Get column key
                column_name = view_columns[column_key][:source] # Get actual table.column name
              
                # Map the correct alias used in SQL SELECT
                column_alias = case column_name
                               when "GroupRemit.name" then "remittance_name"
                               when "Treasury::CashierEntry.amount" then "premium"
                               when "Treasury::CashierEntry.or_no" then "or_no"
                               when "Treasury::CashierEntry.agent_com" then "agent_sf" # ✅ Fix agent_com alias
                               when "PaymentReceipt.receipt_date" then "receipt_date"
                               when "PaymentReceipt.payor" then "payor"
                               else column_name
                               end
              
                base_scope = base_scope.reorder(Arel.sql("#{column_alias} #{order_dir}"))
              end
              
   
              


    # if params[:order].present?
    #   column_index = params.dig("order", "0", "column").to_i
    #   order_dir = params.dig("order", "0", "dir") == "desc" ? "DESC" : "ASC"
    #   column_key = view_columns.keys[column_index] # Get column key
    #   column_name = view_columns[column_key][:source] # Get actual table.column name
  
    #   base_scope = base_scope.reorder(Arel.sql("#{column_name} #{order_dir}"))
    # end

    base_scope
  end
end
