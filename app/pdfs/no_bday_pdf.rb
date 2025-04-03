class NoBdayPdf < BasePdf
  def initialize(process_coverage, batches, view)
    super(
      page_size: 'A4',
      page_layout: :portrait
    )

    @process_coverage = process_coverage
    @group_remit = @process_coverage.group_remit
    @agreement = @group_remit.agreement
    @view = view
    @batches = batches

    fonts
    page_measurements

    letterhead
    titles
    addressee

    body
    table_block
    message_block_2

    signature_block

    if @agreement.agent.present?
      cc_block
    end
  end


  def body
    font_size(10) { text "We acknowledge receipt of your remittance and underwriting documents for Loan Payment Protection Insurance. (Ref O.R. No. #{@group_remit.official_receipt} dated #{@group_remit.or_date}).", align: :left }
    # font_size(10) { text "We acknowledge receipt of your remittance and underwriting documents for Loan Payment Protection Insurance. (Ref O.R. No. #{@group_remit.official_receipt} dated #{@view.to_longdate(@group_remit&.or_date)}).", align: :left }
    move_down 20
    font_size(10) { text "After due assessment of your documents, please be informed of the discrepancies found in the insurance details of the member/s stated below.", align: :left }
    move_down 20
  end

  def table_block

    # bounding_box([30, cursor], width: @w-90) do
      text "No Birthdate", style: :bold, size: 12
      move_down 5

      # Define the table data (5 columns, 3 rows)
      table_data = [
        ["No","Name","Effectivity","Expiry","Loan Amount","Premium Paid"],  # Header row
      ]

      @batches.each_with_index do |batch, index|
        table_data += [
          [index + 1, "#{batch.full_name}", batch.effectivity_date, batch.expiry_date, batch.loan_amount, batch.premium]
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
    font_size(10) { text "In lieu thereof, may we respectfully request for a certification of correct birth date to verify the correct premium to be paid by the member/s. ", leading: 3 }
    move_down 5
    font_size(10) { text "Please submit the said requirements after fifteen (15) working days from receipt of this letter to complete our process. ", leading: 3 }
    move_down 5
    font_size(10) { text "No coverage shall take effect for proposed insured with pending underwriting requirement/s unless there is a written approval of coverage from 1CISP. ", leading: 3 }
    move_down 5
    font_size(10) { text "Thank you for your continued patronage.", leading: 3 }
    move_down 5
    font_size(10) { text "Cooperatively yours,  ", leading: 3 }
    move_down 20
  end

  def signature_block
    # image Rails.root.join("app/assets/images/RSM_Signature.jpg"), width: 75, position: :center
    # image Rails.root.join("app/assets/images/RSM_Signature.jpg"), width: 85
    font_size(10) { text "#{@process_coverage.group_remit.agreement.teams.first.p_sheet_approver("name").upcase}",  style: :bold }
    text "#{@process_coverage.group_remit.agreement.teams.first.p_sheet_approver("designation").upcase}",  style: :italic
    move_down 20
  end

  def cc_block
    # image Rails.root.join("app/assets/images/RSM_Signature.jpg"), width: 75, position: :center
    # image Rails.root.join("app/assets/images/RSM_Signature.jpg"), width: 85
    font_size(10) do
        text "C.C. #{@agreement.agent.signed_name}", style: :bold, align: :left
        # text "Financial Advisor", style: :italic, align: :left
      end
   end

  # def table_block
  #   # Optionally add some content before the table
  #   text "Denied", style: :bold, size: 12
  #   move_down 5

  #   # Define the table data
  #   table_data = [
  #     ["No", "Name", "Age", "Remark", "Premium Paid"],  # Header row
  #     *Array.new(100) { ["1", "Dulawan, Ramon K", "70", "New, overage, and not listed in transferred business list", "900.00"] },
  #     [{ content: "Total Net Premium Refund", colspan: 4 }, "900.00"]  # Total row
  #   ]

  #   # Create the table without a bounding box
  #   table(table_data, header: true, position: :center, width: bounds.width) do
  #     cells.style(border_color: "000000", border_width: 0.5, padding: 5)
  #     row(0).style(background_color: "CCCCCC", font_style: :bold)  # Header styling
  #   end
  # end

end