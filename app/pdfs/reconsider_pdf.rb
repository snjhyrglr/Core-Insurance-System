class ReconsiderPdf < BasePdf
  def initialize(process_coverage, batches, view)
    super(
      page_size: 'A4',
      page_layout: :portrait
    )

    @process_coverage = process_coverage
    @group_remit = @process_coverage.group_remit
    @agreement = @group_remit.agreement
    @view = view
    @reconsidered_batches = batches

    fonts
    page_measurements

    letterhead
    titles
    addressee

    body
    table_block
    message_block_2

    signature_block
  end

  def body
    font_size(10) { text "We acknowledge receipt of your remittance and underwriting documents for #{@agreement.plan}. (Ref O.R. No. #{@group_remit.official_receipt} dated #{@view.to_longdate(@group_remit&.or_date)}.", align: :left }
    # font_size(10) { text "We acknowledge receipt of your remittance and underwriting documents for Loan Payment Protection Insurance. (Ref O.R. No. #{@group_remit.official_receipt} dated #{@view.to_longdate(@group_remit&.or_date)}).", align: :left }
    move_down 20
    font_size(10) { text "After due assessment of your documents, please be informed that the insurance coverage of your member/s stated below has been reconsidered and approved for this period only despite of ineligibility. However, renewal of their insurance coverage after this period will no longer be accepted.", align: :left }
    move_down 20
  end

  def table_block
    table_data = [
      ["Name", "Effectivity", "Expiry", "Age", "Terms", "Original Sum Insured", "Premium Paid", "Remarks"],  # Header row
    ]

    @reconsidered_batches.each do |batch|
      remark = batch.batch_remarks.find_by(status: :reconsidered).remark
      table_data += [
        [batch.full_name, @view.month_day_year(batch.effectivity_date), @view.month_day_year(batch.expiry_date), batch.age, batch.terms, @view.to_curr(batch.loan_amount), @view.to_curr(batch.premium), remark]
      ]
    end
    
    table(table_data, header: false, position: :center) do
      cells.style(border_color: "000000", border_width: 0.5, padding: 5)
      row(0).style(background_color: "CCCCCC", font_style: :bold)  # Header styling
    end
    move_down 20
  end

  def message_block_2
    font_size(10) { text "For further inquiries, please feel free to call #{@agreement.agent.signed_name} at 09123456789. ", leading: 3 }
    move_down 5
  end

  def signature_block
    font_size(10) { text "#{@process_coverage.group_remit.agreement.teams.first.p_sheet_approver("name").upcase}",  style: :bold }
    text "#{@process_coverage.group_remit.agreement.teams.first.p_sheet_approver("designation").upcase}",  style: :italic
    move_down 20
  end
end