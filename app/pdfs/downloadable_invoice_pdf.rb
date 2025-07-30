class DownloadableInvoicePdf < Prawn::Document
  def initialize(entry, view_context, host)
    super(
      page_size: 'LETTER',
      page_layout: :portrait,
      margin: [15, 35, 10, 35]
    )

    @entry = entry
    @view = view_context
    @host = host

    self.font_families.update("Roboto" => {
      :normal => Rails.root.join("app/assets/fonts/Roboto/Roboto-Regular.ttf"),
      :italic => Rails.root.join("app/assets/fonts/Roboto/Roboto-Italic.ttf"),
      :bold => Rails.root.join("app/assets/fonts/Roboto/Roboto-Bold.ttf"),
      :bold_italic => Rails.root.join("app/assets/fonts/Roboto/Roboto-BoldItalic.ttf")
    }
  )
    font "Roboto", size: 9

    @h = bounds.height
    @w = bounds.right

    half_sheet_layout("PR")
  end

  def half_sheet_layout(copy_for)
    vat_status = @entry.vatable ? "VAT" : "NON-VAT"

    bounding_box([0, bounds.top], width: @w, height: @h) do

        letterhead
        date_block

      if vat_status == "NON-VAT"
        settlement_table
        invoice_details
        discount_table
      elsif vat_status == "VAT"
        settlement_table_2
        invoice_details_2
        discount_table_2
      end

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
      text @entry.branch.name.upcase, size: 8, inline_format: true, align: :center
      font_size(7) do
        text @entry.branch.get_address, inline_format: true, align: :center
        text "Tel. Nos. : #{@entry.branch.tel_no}", inline_format: true, align: :center

        vat_status = @entry.vatable ? "VAT" : "NON-VAT"

        text "#{vat_status} REG. TIN: #{@entry.branch&.tin}", inline_format: true, align: :center
      move_down 8
      text "INVOICE", size: 10, inline_format: true, align: :center, style: :bold
      end
    end
  end
end

def date_block
bounding_box([35, cursor - 5], width: @w, height: 20) do

  bounding_box([@w / 2, bounds.top - 7], width: @w / 2, height: 45) do
    text "Date: <b> #{@view.l(@entry.or_date, format: :long)} </b>", size: 8, align: :center, inline_format: true

    end
  end
end

# ------------------ NON-VAT ------------------ #

def settlement_table
  bounding_box([20, cursor - 10], width: 160, height: 180) do
    #stroke_bounds
    # Table Data
    table_data = [
      ["Quantity", "Unit Cost"],
      ["", ""],
      ["", ""],
      ["Total Sales", @view.psheet_currency(@entry.amount)],
      ["Less:", ""],
      ["    Discount", @view.psheet_currency(@entry.service_fee)],
      ["    (SC/PWD/NAAC/MOV/SP)", ""],
      ["    Withholding Tax", @view.psheet_currency(@entry.withholding_tax)],
      ["", ""],
      ["Others", @view.psheet_currency(@entry.unuse)],
      ["", ""],
      ["Total Amount Due", @view.psheet_currency(@entry.deposit)],
      ["", ""],
      ["", ""],
      ["", ""],
      [{ content: "Form of Payment", colspan: 2 }],
      [{ content: " ", colspan: 2 }],
    ]

    # Table Layout and Styling
    table(table_data, position: :center, width: 160) do |t|
      t.column_widths = [80, 80]
      t.cell_style = { padding: [3, 5, 3, 5], borders: [:left, :right] }

      t.row(0).borders = [:left, :right, :top, :bottom]

      t.rows(0..1).size = 8
      t.rows(0..1).style(align: :center)

      t.rows(2..-2).size = 7
      t.row(6).size = 4.5

      t.row(5..9).column(0).padding = [3, 3, 0, 20]  # SC/PWD Discount
      #t.row(6).column(0).padding = [3, 3, 0, 20]  # Withholding Tax

      # Style para sa Form of Payment
      t.row(-1).padding = [5, 5, 5, 5]
      t.row(-1).columns(0..1).borders = [:left, :right, :bottom]
      t.row(-2).columns(0..1).borders = [:left, :right, :top]

      t.rows(11).style(align: :left, font_style: :bold)

      t.columns(1).style(align: :center)
    end

    bounding_box([0, cursor + 20], width: 160, height: 20) do
      #stroke_bounds
      draw_text "Cash", size: 8, at: [30, 10]
      draw_text "Check", size: 8, at: [100, 10]
      stroke_rectangle [15, 18], 10, 10
      stroke_rectangle [85, 18], 10, 10
    end
  end
end

def discount_table
  bounding_box([200, cursor + 10], width: 170, height: 31) do
    #stroke_bounds
    # Table Data
    table_data = [
      ["Sr. Citizen TIN", ":"],
      ["SC/PWD/NAAC/MOV/SP No.", ":"],
      ["SC/PWD/NAAC/MOV/SP Signature", ":"],
    ]

    # Table Layout and Styling
    table(table_data, position: :center, width: 170) do |t|
      t.column_widths = [85, 85]
      t.cell_style = { padding: [2.5, 2, 2.5, 2], borders: [:left, :right] }
      t.row(0..3).borders = [:left, :right, :top, :bottom]
      t.column(0).borders = [:left, :top, :bottom]
      t.column(1).borders = [:right, :top, :bottom]

      t.rows(0..3).size = 5
      t.rows(0..3).style(align: :left, font_style: :bold)
    end
  end
end


def invoice_details
  bounding_box([200, cursor + 175], width: 320, height: 150) do
    #stroke_bounds
    bounding_box([0, bounds.top], width: 320) do

      bounding_box([0, bounds.top], width: 55, height: 30) do
      text "Received from", size: 8, inline_format: true

      bounding_box([60, bounds.top], width: 300, height: 30) do
      #stroke_bounds
      fao = "FAO: #{@entry.fao.upcase}" if @entry.fao.present?
      coop_branch = @entry.coop_branch.name.upcase if @entry.coop_branch.present?
      text "<b> #{@entry.payor_name} #{coop_branch.present? ? " - #{coop_branch} " : ""} #{fao}</b>", size: 8, inline_format: true
      move_down 10
    end
  end

    bounding_box([0, cursor], width: 35, height: 15) do
      #stroke_bounds
      text "with TIN", size: 8, align: :left

      bounding_box([40, bounds.top], width: 135, height: 15) do
        #stroke_bounds
        if @entry.entriable_type == "Cooperative"
          text "<b>#{@entry.entriable&.tin_number}</b>", size: 8, align: :left, inline_format: true
        else
          text "<b></b>", size: 8, align: :left, inline_format: true
        end
      end

      bounding_box([180, bounds.top], width: 140, height: 15) do
        #stroke_bounds
        text "and address at", size: 8, align: :left
      end
    end

      bounding_box([0, cursor], width: 320, height: 30) do
        #stroke_bounds
        text "<b>#{@entry.address}</b>", size: 8, align: :left, inline_format: true
      end

    bounding_box([0, cursor], width: 370, height: 20) do
      #stroke_bounds
      text "the sum of <b> #{@entry.amount_to_words}</b>", size: 8, align: :left, inline_format: true
    end

    bounding_box([0, cursor], width: 320, height: 10) do
      #stroke_bounds
      text "pesos (₱", size: 8, align: :left

    bounding_box([35, bounds.top], width: 60, height: 10) do
      #stroke_bounds
      # text @entry.amount.to_s, size: 8, align: :center, style: :bold
      text @view.to_number(@entry.deposit.to_s), size: 8, align: :center, style: :bold
    end

    bounding_box([100, bounds.top], width: 10, height: 10) do
      #stroke_bounds
      text ")", size: 8, align: :left
    end

    bounding_box([105, bounds.top], width: 100, height: 10) do
      #stroke_bounds
      text "In partial/full payment for", size: 8, align: :left
    end

    bounding_box([200, bounds.top], width: 120, height: 30) do
      #stroke_bounds
      text "<b>#{@entry.particulars}</b>", size: 8, align: :left, inline_format: true
    end
  end
end


    bounding_box([190, bounds.bottom + 10], width: 150) do
      #stroke_bounds
      text "By: <b>#{@entry.employee.get_fullname} </b>", size: 8, align: :left, inline_format: true
      move_down 4
      text "Cashier / Authorized Representative", size: 8, align: :center
      move_down 8
    end

    ## INVOICE NO.
    bounding_box([190, bounds.bottom + -20], width: 150) do
      #stroke_bounds
      text "No. <color rgb='FF0000'>#{@entry.or_no}</color>", size: 12, align: :left, style: :bold, inline_format: true
    end

  end
end

# ------------------ VAT ------------------ #

def settlement_table_2
  bounding_box([20, cursor - 10], width: 160, height: 180) do
    #stroke_bounds
    # Table Data
    table_data = [
      [{ content: "In settlement of the following:", colspan: 2, align: :center }],
      ["Invoice No.", "Amount"],
      ["", ""],
      ["Total Sales", @view.psheet_currency(@entry.amount)],
      ["Less: SC/PWD Discount", @view.psheet_currency(@entry.service_fee)],
      ["Withholding Tax", @view.psheet_currency(@entry.withholding_tax)],
      ["Total Amount Due", @view.psheet_currency(@entry.deposit)],
      ["", ""],
      ["", ""],
      ["", ""],
      ["VATable Sales", @view.psheet_currency(@entry.vatable_amount)],
      ["VAT-Exempt Sales", @view.psheet_currency(@entry.vat_exempt)],
      ["Zero Rated Sales", @view.psheet_currency(@entry.zero_rated)],
      ["Value Added Tax", @view.psheet_currency(@entry.vat)],
      ["Total Sales", @view.psheet_currency(@entry.amount)],
      ["", ""],
      [{ content: "Form of Payment", colspan: 2 }],
      [{ content: " ", colspan: 2 }],
    ]

    # Table Layout and Styling
    table(table_data, position: :center, width: 160) do |t|
      t.column_widths = [80, 80]
      t.cell_style = { padding: [2, 2, 2, 2], borders: [:left, :right] }

      t.row(0).borders = [:left, :right, :top, :bottom]

      #Font Size and Sytyle
      t.rows(0..1).size = 8
      t.rows(0..1).style(align: :center)
      t.rows(2..-2).size = 7

      #t.row(5).column(0).padding = [0, 0, 0, 20]  # SC/PWD Discount
      #t.row(6).column(0).padding = [0, 0, 0, 20]  # Withholding Tax

      # Style para sa Form of Payment
      t.row(-1).padding = [5, 5, 5, 5]
      t.row(-1).columns(0..1).borders = [:left, :right, :bottom]
      t.row(-2).columns(0..1).borders = [:left, :right, :top]

      # Apply center alignment to all cells in column 1
      t.columns(1).style(align: :center)

    end

    bounding_box([0, cursor + 20], width: 160, height: 20) do
      #stroke_bounds
      draw_text "Cash", size: 8, at: [30, 10]
      draw_text "Check", size: 8, at: [100, 10]
      stroke_rectangle [15, 18], 10, 10
      stroke_rectangle [85, 18], 10, 10
    end
  end
end

def discount_table_2
  bounding_box([200, cursor + 10], width: 170, height: 31) do
    #stroke_bounds
    # Table Data
    table_data = [
      ["Sr. Citizen TIN", ":"],
      ["SC/PWD/NAAC/MOV/SP No.", ":"],
      ["SC/PWD/NAAC/MOV/SP Signature", ":"],
    ]

    # Table Layout and Styling
    table(table_data, position: :center, width: 170) do |t|
      t.column_widths = [85, 85]
      t.cell_style = { padding: [2.5, 2, 2.5, 2], borders: [:left, :right] }
      t.row(0..3).borders = [:left, :right, :top, :bottom]
      t.column(0).borders = [:left, :top, :bottom]
      t.column(1).borders = [:right, :top, :bottom]

      t.rows(0..3).size = 5
      t.rows(0..3).style(align: :left, font_style: :bold)
    end
  end
end


def invoice_details_2
  bounding_box([200, cursor + 175], width: 320, height: 150) do
    #stroke_bounds
    bounding_box([0, bounds.top], width: 320) do

      bounding_box([0, bounds.top], width: 55, height: 30) do
      text "Received from", size: 8, inline_format: true

      bounding_box([60, bounds.top], width: 300, height: 30) do
      #stroke_bounds
      fao = "FAO: #{@entry.fao.upcase}" if @entry.fao.present?
      coop_branch = @entry.coop_branch.name.upcase if @entry.coop_branch.present?
      text "<b> #{@entry.payor_name} #{coop_branch.present? ? " - #{coop_branch} " : ""} #{fao}</b>", size: 8, inline_format: true
      move_down 10
    end
  end

    bounding_box([0, cursor], width: 35, height: 15) do
      #stroke_bounds
      text "with TIN", size: 8, align: :left

      bounding_box([40, bounds.top], width: 135, height: 15) do
        #stroke_bounds
        if @entry.entriable_type == "Cooperative"
          text "#{@entry.entriable&.tin_number}", size: 8, align: :left, inline_format: true
        else
          text "<b></b>", size: 8, align: :left, inline_format: true
        end
      end

      bounding_box([180, bounds.top], width: 140, height: 15) do
        #stroke_bounds
        text "and address at", size: 8, align: :left
      end
    end

      bounding_box([0, cursor], width: 320, height: 30) do
        #stroke_bounds
        text "<b>#{@entry.address}</b>", size: 8, align: :left, inline_format: true
      end

      bounding_box([0, cursor], width: 320, height: 15) do
        #stroke_bounds
        text "engaged in the business style of <b>", size: 8, align: :left, inline_format: true
      end

    bounding_box([0, cursor], width: 370, height: 20) do
      #stroke_bounds
      text "the sum of <b> #{@entry.amount_to_words}</b>", size: 8, align: :left, inline_format: true
    end

    bounding_box([0, cursor], width: 320, height: 10) do
      #stroke_bounds
      text "pesos (₱", size: 8, align: :left

    bounding_box([35, bounds.top], width: 60, height: 10) do
      #stroke_bounds
      text @view.psheet_currency(@entry.deposit), size: 8, align: :center, style: :bold
    end

    bounding_box([100, bounds.top], width: 10, height: 10) do
      #stroke_bounds
      text ")", size: 8, align: :left
    end

    bounding_box([105, bounds.top], width: 100, height: 10) do
      #stroke_bounds
      text "In partial/full payment for", size: 8, align: :left
    end

    bounding_box([200, bounds.top], width: 120, height: 30) do
      #stroke_bounds
      text "<b>#{@entry.particulars}</b>", size: 8, align: :left, inline_format: true
    end
  end
end


    bounding_box([190, bounds.bottom + 10], width: 150) do
      #stroke_bounds
      text "By: <b>#{@entry.employee.get_fullname} </b>", size: 8, align: :left, inline_format: true
      move_down 4
      text "Cashier / Authorized Representative", size: 8, align: :center
      move_down 8
    end

    ## INVOICE NO.
    bounding_box([190, bounds.bottom + -20], width: 150) do
      #stroke_bounds
      text "No. <color rgb='FF0000'>#{@entry.or_no}</color>", size: 12, align: :left, style: :bold, inline_format: true
    end

  end
end

  def footer_text
    bounding_box([35, cursor - 70], width: bounds.right - 70) do
      #stroke_bounds
      move_down 3
      text '"<b><u>THIS DOCUMENT IS NOT VALID FOR CLAIMING INPUT TAXES</u></b>"',
           size: 9, align: :center, inline_format: true
    end
  end
end
