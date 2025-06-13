class UnderpaymentPdf < BasePdf
  def initialize(process_coverage, batches, view)
    super(
      page_size: 'A4',
      page_layout: :portrait
    )

    @process_coverage = process_coverage
    @group_remit = @process_coverage.group_remit
    @agreement = @group_remit.agreement
    @view = view
    @adjusted_batches = batches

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
    font_size(10) { text "We acknowledge receipt of your remittance and underwriting documents for Loan Payment Protection Insurance. (Ref O.R. No. #{@group_remit.official_receipt} dated.", align: :left }
    # font_size(10) { text "We acknowledge receipt of your remittance and underwriting documents for Loan Payment Protection Insurance. (Ref O.R. No. #{@group_remit.official_receipt} dated #{@view.to_longdate(@group_remit&.or_date)}).", align: :left }
    move_down 20
    font_size(10) { text "After due assessment of your documents, please be informed of the discrepancies found in the insurance details of the members/s stated below:", align: :left }
    move_down 20
  end

  def table_block

    # bounding_box([30, cursor], width: @w-90) do
      text "DISCREPANCIES (UNDERPAYMENT)", style: :bold, size: 12
      move_down 5

      # Define the table data (5 columns, 3 rows)
      table_data = [
        ["Name", "Effectivity", "Expiry", "Terms", "Original Sum Insured", "Correct Premium Due", "Adjusted Sum Insured", "Premium Paid", "Underpayment", "No. of months premium paid is good for"],  # Header row
      ]

      @adjusted_batches.each do |ab|
        under_payment = ab.adjusted_premium - ab.coverageable.premium
        # under_payment = ab.system_premium - ab.lppi_premium_due
        month_paid = (ab.coverageable.premium) / (ab.adjusted_premium / ab.coverageable.terms)
        table_data += [
          ["#{ab.coverageable.full_name}", @view.month_day_year(ab.coverageable.effectivity_date), @view.month_day_year(ab.coverageable.expiry_date), ab.coverageable.terms, @view.to_curr(ab.coverageable.loan_amount), @view.to_curr(ab.adjusted_premium), @view.to_curr(ab.adjusted_coverage), @view.to_curr(ab.coverageable.premium), @view.to_curr(under_payment), @view.to_number(month_paid)]
        ]
      end
      
      # Create the table
      table(table_data, header: false, position: :center) do
        cells.style(border_color: "000000", border_width: 0.5, padding: 5)
        row(0).style(background_color: "CCCCCC", font_style: :bold)  # Header styling
         # Align the merged cell to the right
      end
      # transparent(0.5) { stroke_bounds }
    # end
  end

  def message_block_2
    move_down 20
    font_size(10) { text "In lieu thereof, may we respectfully request for certification of correct effectivity date, expiry date and term of loan to verify the correct premium to be paid by the member/s.", leading: 3 }
    move_down 10
    font_size(10) { text "If we do not hear from you after fifteen (15) working days, the Adjusted Sum Insured (As per Premium Paid) will be applied for the member/s.", leading: 3 }
    move_down 10
    font_size(10) { text "Please submit the said requirements within fifteen (15) working days from receipt of this letter to complete our process.", leading: 3 }
    move_down 10
    font_size(10) { text "No coverage shall take effect for proposed insured with pending underwriting requirement/s unless there is a written approval of coverage from 1CISP.", leading: 3, style: :bold }
    move_down 10
    font_size(10) { text "For further inquiries, please feel free to call #{@agreement.agent.signed_name} at 0908-892-4824 / 0927-987-7213.", leading: 3 }
    move_down 10
    font_size(10) { text "Thank you for your continued patronage.", leading: 3 }
    move_down 10
    font_size(10) { text "Cooperatively yours,  ", leading: 3 }
    move_down 20
  end

  def signature_block
    # font_size(10) { text "#{@process_coverage.group_remit.agreement.teams.first.p_sheet_approver("name").upcase}",  style: :bold }
    # text "#{@process_coverage.group_remit.agreement.teams.first.p_sheet_approver("designation").upcase}",  style: :italic
    font_size(10) { text "#{@process_coverage.processor.get_fullname.upcase}",  style: :bold }
    text "#{@process_coverage.processor.designation.upcase}",  style: :italic
    move_down 20
  end

end