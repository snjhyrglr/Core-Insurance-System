class UtransmittalPdf < BasePdf
  include ActionView::Helpers::NumberHelper  # For number_to_currency

  def initialize(transmittal, process_coverages, view)
    super(
      page_size: 'A4',
      page_layout: :portrait
    )

    @transmittal = transmittal
    @process_coverages = process_coverages
    @current_user = @transmittal.user.userable
    @view = view

    fonts
    page_measurements

    letterhead
    transmittal_title
    result_section
    # titles

    signature_block
  end

  def transmittal_title
    font_size(14) { text "#{@transmittal.code}", style: :bold, align: :center }
    move_down 8
    font_size(10) do
      text "#{@view.to_longdate(@transmittal&.created_at)}", align: :left
    end
    move_down 20
  end

  def result_section
    if @transmittal.mis?
      report_header = ['Remittance Code', 'Invoice', 'Date', 'Cooperative', 'Plan', 'Count', 'Premium', 'Status']
    else
      report_header = ['O.R. No.', 'O.R. Date', 'Cooperative', 'Plan', 'Count']
    end

    report_data = [report_header]
    data_count = @process_coverages.count

    if @transmittal.mis?
      @transmittal.transmittal_ors.each do |record|
        remittance = record.transmittable

        code = remittance.name
        or_no = record.receipt_number.nil? ? "-" : record.receipt_number
        or_date = remittance.or_date.nil? ? "-" : remittance.or_date
        coop = remittance.agreement&.cooperative.name
        plan = remittance.agreement&.plan&.acronym
        count = remittance&.batches.count
        prem = remittance&.total_premium_paid("all")
        status = remittance&.status

        report_data += [[
          code, or_no, or_date, coop, plan, count, number_to_currency(prem, unit: '', precision: 2), status.titleize
        ]]
      end
    else
      @process_coverages.each do |record|
        remittance = record.group_remit
        invoice = remittance.cashier_entries
        or_no = record.get_or_number.nil? ? "-" : record.get_or_number
        or_date = record.get_or_date.nil? ? "-" : record.get_or_date
        coop = record.group_remit&.agreement&.cooperative.name
        plan = record.group_remit&.agreement&.plan&.acronym
        count = record.group_remit&.batches.count

        report_data += [[
          or_no, or_date, coop, plan, count
        ]]
      end
    end

    # report_data = [
    #        ['gehpbatosid4pp_oak6f', "Apple Chibn \n f7euq", 'BLOCKED'],
    #        ['gehpbatosid4pp_oak6f', "Apple Chibn \n f7euq", 'PASSED']]

    report_data_options = {
     width: @document_width,
     row_colors: ['ffffff'],
     cell_style: {
      border_width: 1,
      borders: [:bottom],
      border_color: 'c9ced5',
     }
    }


    table(report_data, report_data_options.merge(width: bounds.width)) do |table|
    # test_status = table.rows(1..-1).column(-1)

      # table.row(0..1).border_width = 0.5
      table.row(0).column(2).size = 9
      table.row(0).background_color = 'EDEFF5'
      # table.row(1..-1).column(1..2).align = :center
      # table.row(1).text_color = '465579'
      table.row(0).size = 10
      table.row(1..data_count).size = 6
      table.row(1..-1).padding = [10, 15]
      table.row(0).padding = [7, 15]
      # table.column(0).width = 90
      # table.column(1).width = 55
      # table.column(2).width = 50
      # table.column(3).width = 90
      # table.column(4).width = 50
      # table.column(5).width = 55
      # table.column(6).width = 70
      # table.column(7).width = 60
    end

    move_down 20
  end

  def signature_block
    # image Rails.root.join("app/assets/images/RSM_Signature.jpg"), width: 75, position: :center
    # image Rails.root.join("app/assets/images/RSM_Signature.jpg"), width: 85
    font_size(10) { text "#{@current_user.get_fullname.upcase}",  style: :bold }
    text "#{@current_user.designation.upcase}",  style: :italic
    move_down 20
  end

end
