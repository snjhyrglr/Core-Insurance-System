module Treasury::ReportsHelper
  def report_type_options(selected_value = nil)
    options_for_select([
      ['📄 Select a report...', ''],
      ['⏳ Aged Receivables', 'aged_receivables'],
      ['🏦 Bank Deposit Report', 'bank_deposit'],
      ['💰 Bank Deposits Summary', 'deposits_summary'],
      ['📋 Collections Report', 'collection_index'],
      ['🧑‍💼 Collection Per Agent Report', 'collection_per_agent'],
      ['📦 Collection Per Plan Report', 'collection_per_plan'],
      ['❌ Cancelled Checks Report', 'cancelled_checks'],
      ['❌ Cancelled Invoices Report', 'cancelled_invoices'],
      ['❌ Cancelled Receipts Report', 'cancelled_receipts'],
      ['🧾 Receivables Report', 'receivables'],
      ['🏭 Production Report', 'production_report']
    ], selected_value)
  end

  def bank_options(selected_value = nil)
    options_from_collection_for_select(
      Treasury::Account.bank_accounts,
      :id,
      :name,
      selected_value
    )
  end

  def agent_options(selected_value = nil)
    options_from_collection_for_select(
      Agent.order(:last_name),
      :id,
      :to_s,
      selected_value
    )
  end

  def plan_options(selected_value = nil)
    options_from_collection_for_select(
      Plan.order(:name),
      :id,
      :name,
      selected_value
    )
  end

  def date_field_options(field_name, current_value, default_value)
    {
      data: {
        controller: 'flatpickr',
        flatpickr_max_date: Date.today,
        flatpickr_next_arrow: 'Next',
        flatpickr_prev_arrow: 'Prev',
        treasury_reports_target: field_name.to_s.camelize(:lower)
      },
      placeholder: "Select #{field_name.to_s.humanize.downcase}",
      class: 'form-control text-center',
      value: current_value.present? ? current_value : default_value
    }
  end

  def render_product_category_radio_buttons(form, report_type = nil)
    content_tag(:div, class: 'product-category-options') do
      safe_join([
        (report_type == 'production_report' ? nil : product_category_radio_button(form, 'all', 'All Categories')),
        product_category_radio_button(form, 'life', 'Life'),
        product_category_radio_button(form, 'nonlife', 'Nonlife')
      ].compact)
    end
  end

  private

  def product_category_radio_button(form, value, label)
    content_tag(:div, class: 'form-check') do
      form.radio_button(:product_category, value,
        class: 'form-check-input',
        id: "product_category_#{value}",
        data: { treasury_reports_target: 'productCategoryRadio' }
      ) + content_tag(:label, label,
        class: 'form-check-label',
        for: "product_category_#{value}"
      )
    end
  end
end
