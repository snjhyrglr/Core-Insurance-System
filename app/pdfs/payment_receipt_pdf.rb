class PaymentReceiptPdf < Prawn::Document
  def initialize(payment_receipt, view_context, host)
    super(
      page_size: [612, 396], # Half letter size
      page_layout: :portrait,
      margin: [15, 35, 10, 35] # Add margins to control space
    )
    @payment_receipt = payment_receipt
    @view = view_context
    @host = host
    self.font_families.update("Roboto" => {
      :normal => Rails.root.join("app/assets/fonts/Roboto/Roboto-Regular.ttf"),
      :italic => Rails.root.join("app/assets/fonts/Roboto/Roboto-Italic.ttf"),
      :bold => Rails.root.join("app/assets/fonts/Roboto/Roboto-Bold.ttf"),
      :bold_italic => Rails.root.join("app/assets/fonts/Roboto/Roboto-BoldItalic.ttf")
    })
    font "Roboto", size: 9
    @h = bounds.height
    @w = bounds.right
    half_sheet_layout("PR")
  end

  def half_sheet_layout(copy_for)
    bounding_box([0, bounds.top], width: @w, height: @h) do
      letterhead
      pr_block
      transparent(0.2) { stroke_horizontal_line bounds.left, bounds.right, at: cursor + 25 }
      name_block
      transparent(0.2) { stroke_horizontal_line bounds.left, bounds.right, at: cursor }
      amount_table
      signature_block
      footer_text
    end
  end

  def letterhead
  bounding_box([bounds.left, bounds.top], width: bounds.width) do
    bounding_box([90, bounds.top + 5], width: 55) do  # Changed from 35 to 45
      image Rails.root.join("app/assets/images/cisp_logo.jpg"), width: 55
    end

    bounding_box([45, bounds.top], width: bounds.width - 50) do
      text "1 COOPERATIVE INSURANCE SYSTEM OF THE PHILIPPINES", size: 10, style: :bold, align: :center
      text "LIFE AND GENERAL INSURANCE (1 CISP)", size: 10, style: :bold, align: :center
      text "HEAD OFFICE", size: 8, inline_format: true, align: :center
      font_size(7) do
        text "1CISP Building, 11 Mapagbigay cor. Maunlad St., Brgy. Pinyahan, Quezon City", inline_format: true, align: :center
        text "Tel. Nos. : 02 8556 2700 * 02 7092 0529", inline_format: true, align: :center

        # Get the vatable status from treasury_cashier_entries
        invoice = @payment_receipt.invoices.first
        cashier_entry = Treasury::CashierEntry.find_by(id: invoice&.id)
        vat_status = cashier_entry&.vatable? ? "VAT" : "NON-VAT"

        text "#{vat_status} REG. TIN: 000-658-963-000", inline_format: true, align: :center
      end
    end
  end
end

  def pr_block
  bounding_box([35, cursor - 25], width: @w, height: 70) do
    bounding_box([0, bounds.top], width: @w / 2, height: 70) do
      text "<b>Payment Date:</b> #{@view.l(@payment_receipt.receipt_date, format: :long)}", size: 8, inline_format: true

      # For Cash checkbox
      if @payment_receipt.cash
        fill_color '000000'  # Black
        fill_rectangle [13, bounds.top - 13], 10, 10
        stroke_rectangle [13, bounds.top - 13], 10, 10
      else
        stroke_rectangle [13, bounds.top - 13], 10, 10
      end

      # For Check checkbox
      if @payment_receipt.check
        fill_color '000000'  # Black
        fill_rectangle [13, bounds.top - 26], 10, 10
        stroke_rectangle [13, bounds.top - 26], 10, 10
      else
        stroke_rectangle [13, bounds.top - 26], 10, 10
      end

      # Reset fill color to default
      fill_color '000000'

      draw_text "Cash", size: 8, at: [25, bounds.top - 20]
      draw_text "Check", size: 8, at: [25, bounds.top - 35]
    end

    bounding_box([@w / 2, bounds.top - 7], width: @w / 2, height: 45) do
      font_size(11) { text "COLLECTION RECEIPT", style: :bold, align: :center }
      move_down 3
      font_size(14) { text "#{@payment_receipt.receipt_no}", color: 'CC0000', align: :center }
    end
  end
end

  def name_block
  bounding_box([35, bounds.top - 126], width: @w - 70) do
    text "RECEIVED FROM", size: 9, style: :bold, align: :left
    move_down 3
    bounding_box([13, cursor], width: bounds.width) do
      # Get data directly from treasury_cashier_entries
      cashier_entry = Treasury::CashierEntry.find_by(id: @payment_receipt.invoices.first.id)

      # Get the entriable record using GlobalID
      entriable = GlobalID::Locator.locate(cashier_entry.global_entriable)

      # Get name and address based on product category
      if cashier_entry.product_category == "nonlife"
        name = entriable.policyholder_name
        address = entriable.policyholder_address&.gsub('<br>', ', ')
      else
        name = cashier_entry.coop.name
        address = cashier_entry.coop.get_address&.gsub("\n", ', ')
      end

      data = [
        ["Name.", ":", name],
        ["TIN", ":", (entriable.try(:tin_number) || 'N/A')],
        ["Address.", ":", address.to_s.gsub(/,\s+/, ', ')]
      ]

      table(data, width: bounds.width, cell_style: {
        size: 8,
        borders: [],
        padding: [1, 2]
      }) do |t|
        t.column(0).width = 50
        t.column(1).width = 10
        t.column(2).style { |cell| cell.font_style = :bold }
      end
    end
    move_down 2
    transparent(0.2) { stroke_horizontal_line bounds.left, bounds.right, at: cursor }
  end
end

def amount_table
move_down 8
bounding_box([35, cursor], width: @w - 70) do
  # Get data from treasury_cashier_entries
  invoice = @payment_receipt.invoices.first
  cashier_entry = Treasury::CashierEntry.find_by(id: invoice&.id)

  # Format amount with 2 decimal places
  formatted_amount = sprintf('%.2f', cashier_entry&.amount.to_f).gsub(/(\d)(?=(\d{3})+(?!\d))/, '\\1,')

  data = [
    ['DESCRIPTION OF TRANSACTION/NATURE OF SERVICE', 'AMOUNT'],
    [
      {
        content: @payment_receipt.particulars.to_s,  # Just the particulars
        align: :right,
        size: 8,
        padding: [40, 5, 0, 0]  # [top, right, bottom, left] - added top padding to move text down
      },
      {
        content: formatted_amount,
        align: :center
      }
    ]
  ]

  table(data, width: bounds.width) do |t|
    t.header = true
    t.column_widths = [bounds.width - 150, 150]
    t.cells.padding = [3, 5]
    t.cells.borders = [:top, :bottom, :left, :right]
    t.cells.border_width = 0.5
    t.row(0).font_style = :bold
    t.row(0).align = :center
    t.row(0).size = 8
    t.row(1).height = 70
  end

  move_down 3
  bounding_box([bounds.width - 150, cursor], width: 150) do
    draw_text "TOTAL PAID AMOUNT", style: :bold, size: 8, at: [- 85, bounds.top - 15]
    line_width 0.5
    stroke_rectangle [0, cursor], 150, 20

    text_box formatted_amount,
             at: [0, cursor],
             width: 150,
             height: 20,
             align: :center,
             valign: :center,
             size: 10,
             style: :bold
  end
end
end

  def signature_block
    move_down 35
    bounding_box([35, cursor], width: 200) do
      stroke_horizontal_rule
      move_down 2
      text "Cashier/Authorized Representative", size: 7, align: :center
    end
  end

  def footer_text
    move_down 25
    bounding_box([35, cursor], width: @w - 70) do

    move_down 3
    text '"THIS DOCUMENT IS NOT VALID FOR CLAIMING INPUT TAXES"',
           size: 7, align: :center, style: :bold_italic

    move_down 3
    # Draw second full-width line
    save_graphics_state do
      line_width 0.5
      stroke_horizontal_line -35, bounds.right + 35, at: cursor
    end
    move_down 3

      bounding_box([0, cursor], width: bounds.width) do
        font_size(5) do
          bounding_box([0, cursor], width: bounds.width / 2) do
            text "PERMIT TO USE LOOSE LEAF NO.: 034110201800024"
            text "DATE ISSUED: 21-06-2023"
          end

          bounding_box([380, cursor + 10], width: 250) do  # Using absolute position
            text "APPROVED SERIES: 000001-050000", align: :left
            text "BIR AUTHORITY TO PRINT NO.:", align: :left
            text "DATE ISSUED:", align: :left
          end
        end
      end
    end
  end
end
