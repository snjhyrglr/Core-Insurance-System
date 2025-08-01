class PrintableInvoicePdf < Prawn::Document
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

    bounding_box([0, bounds.top - 45], width: @w, height: @h) do
      letterhead
      date_block
      y_position = cursor

      if vat_status == "NON-VAT"
        bounding_box([0, y_position], width: 160) { settlement_table }
        bounding_box([0, y_position], width: 320) { invoice_details }
      else
        bounding_box([0, y_position], width: 160) { settlement_table_2 }
        bounding_box([0, y_position], width: 320) { invoice_details_2 }
      end

    end
  end

  def letterhead
  bounding_box([bounds.left, bounds.top], width: bounds.width) do
    #bounding_box([90, bounds.top + 5], width: 55) do
      #image Rails.root.join("app/assets/images/cisp_logo.jpg"), width: 55
    #end

    bounding_box([45, bounds.top], width: bounds.width - 50) do
      text " ", size: 10, style: :bold, align: :center
      text " ", size: 10, style: :bold, align: :center
      #text @entry.branch.name.upcase, size: 8, inline_format: true, align: :center
      font_size(7) do
      #text @entry.branch.get_address, inline_format: true, align: :center
      text " ", inline_format: true, align: :center
      #vat_status = @entry.vatable ? "VAT" : "NON-VAT"
      text " ", inline_format: true, align: :center
      move_down 8
      text " ", size: 10, inline_format: true, align: :center, style: :bold
        end
      end
    end
  end

  def date_block
    bounding_box([415, bounds.top - 40], width: 100, height: 30) do
    #stroke_bounds
      text " <b> #{@view.l(@entry.or_date, format: :long)} </b>", size: 8, align: :center, inline_format: true
    end
  end

# ------------------ NON-VAT ------------------ #

  def settlement_table
    bounding_box([10, cursor], width: 160, height: 180) do
      table_data = [
        [" ", " "],
        ["", ""],
        ["", ""],
        [" ", @view.psheet_currency(@entry.amount)],
        ["", ""],
        [" ", @view.psheet_currency(@entry.service_fee)],
        [" ", @view.psheet_currency(@entry.withholding_tax)],
        [" ", @view.psheet_currency(@entry.unuse)],
        ["", ""],
        ["", ""],
        [" ", @view.psheet_currency(@entry.deposit)],
      ]

      table(table_data, position: :center, width: 160) do |t|
        t.column_widths = [80, 80]
        t.cell_style = { padding: [3, 5, 3, 5], borders: [] }
        t.rows(0..1).size = 8
        t.rows(0..1).style(align: :center)
        t.rows(2..-2).size = 7
        t.row(5..9).column(0).padding = [3, 3, 0, 20]
        t.columns(1).style(align: :center)
      end
    end
  end

  def invoice_details
    bounding_box([225, cursor], width: 320, height: 150) do
      #stroke_bounds

        bounding_box([0, bounds.top], width: 55, height: 30) do
          text " ", size: 8, inline_format: true
        bounding_box([60, bounds.top], width: 290, height: 30) do
          #stroke_bounds
          fao = "FAO: #{@entry.fao.upcase}" if @entry.fao.present?
          coop_branch = @entry.coop_branch.name.upcase if @entry.coop_branch.present?
          text "<b> #{@entry.payor_name} #{coop_branch.present? ? " - #{coop_branch} " : ""} #{fao}</b>", size: 8, inline_format: true
        move_down 10
    end

        bounding_box([0, cursor], width: 35, height: 15) do
          text " ", size: 8, align: :left
        bounding_box([40, bounds.top], width: 135, height: 15) do
          text "<b></b>", size: 8, align: :left, inline_format: true
      end

        bounding_box([180, bounds.top], width: 140, height: 15) do
          text " ", size: 8, align: :left
          end
        end

        bounding_box([0, cursor], width: 320, height: 35) do
          text "<b>#{@entry.address.present? ? @entry.address : @entry.coop.get_address}</b>", size: 8, align: :left, inline_format: true
        end

      bounding_box([40, cursor], width: 300, height: 20) do
        #stroke_bounds
        text " <b> #{@entry.amount_to_words}</b>", size: 8, align: :left, inline_format: true
      end

      bounding_box([0, cursor], width: 320, height: 10) do
      text " ", size: 8, align: :left

    bounding_box([20, bounds.top - 10], width: 60, height: 10) do
      #stroke_bounds
      # text @entry.amount.to_s, size: 8, align: :center, style: :bold
      text @view.to_number(@entry.deposit.to_s), size: 8, align: :center, style: :bold
    end

    bounding_box([100, bounds.top], width: 10, height: 10) do
      #stroke_bounds
      text " ", size: 8, align: :left
    end

    bounding_box([105, bounds.top], width: 100, height: 10) do
      #stroke_bounds
      text " ", size: 8, align: :left
    end

    bounding_box([210, bounds.top - 10], width: 120, height: 30) do
      #stroke_bounds
      text "<b>#{@entry.particulars}</b>", size: 8, align: :left, inline_format: true
    end
  end
end

    bounding_box([200, bounds.bottom], width: 150) do
      #stroke_bounds
      text " <b>#{@entry.employee.get_fullname} </b>", size: 8, align: :left, inline_format: true
      move_down 4
      text " ", size: 8, align: :center
      move_down 8
    end

  end
end

# ------------------ VAT ------------------ #

def settlement_table_2
    bounding_box([10, cursor], width: 160, height: 180) do
      table_data = [
        [{ content: " ", colspan: 2, align: :center }],
        [" ", " "],
        ["", ""],
        [" ", @view.psheet_currency(@entry.amount)],
        [" ", @view.psheet_currency(@entry.service_fee)],
        [" ", @view.psheet_currency(@entry.withholding_tax)],
        [" ", @view.psheet_currency(@entry.deposit)],
        ["", ""],
        ["", ""],
        ["", ""],
        [" ", @view.psheet_currency(@entry.vatable_amount)],
        [" ", @view.psheet_currency(@entry.vat_exempt)],
        [" ", @view.psheet_currency(@entry.zero_rated)],
        [" ", @view.psheet_currency(@entry.vat)],
        [" ", @view.psheet_currency(@entry.amount)],
      ]

      table(table_data, position: :center, width: 160) do |t|
        t.column_widths = [80, 80]
        t.cell_style = { padding: [2, 2, 2, 2], borders: [] }
        t.rows(2..-1).size = 7
        t.columns(1).style(align: :center)
      end
    end
  end

def invoice_details_2
  bounding_box([225, cursor], width: 320, height: 150) do
    #stroke_bounds
    bounding_box([0, bounds.top], width: 320) do

      bounding_box([0, bounds.top], width: 55, height: 25) do
      text " ", size: 8, inline_format: true

      bounding_box([60, bounds.top], width: 290, height: 25) do
      #stroke_bounds
      fao = "FAO: #{@entry.fao.upcase}" if @entry.fao.present?
      coop_branch = @entry.coop_branch.name.upcase if @entry.coop_branch.present?
      text "<b> #{@entry.payor_name} #{coop_branch.present? ? " - #{coop_branch} " : ""} #{fao}</b>", size: 8, inline_format: true
      move_down 10
    end
  end

    bounding_box([0, cursor], width: 35, height: 15) do
      #stroke_bounds
      text " ", size: 8, align: :left

      bounding_box([40, bounds.top], width: 135, height: 15) do
        #stroke_bounds
        #text "<b> #{@entry&.payor_tin}</b>", size: 8, align: :left, inline_format: true
        if @entry.entriable_type == "Cooperative"
          text "#{@entry.entriable&.tin_number}", size: 8, align: :left, inline_format: true
        else
          text "<b></b>", size: 8, align: :left, inline_format: true
        end
      end

      bounding_box([180, bounds.top], width: 140, height: 15) do
        #stroke_bounds
        text " ", size: 8, align: :left
      end
    end

      bounding_box([0, cursor], width: 320, height: 25) do
        #stroke_bounds
        text "<b>#{@entry.address.present? ? @entry.address : @entry.coop.get_address}</b>", size: 8, align: :left, inline_format: true
      end

      bounding_box([0, cursor], width: 320, height: 15) do
        #stroke_bounds
        text " ", size: 8, align: :left, inline_format: true
      end

    bounding_box([40, cursor], width: 300, height: 20) do
      #stroke_bounds
      text "<b> #{@entry.amount_to_words}</b>", size: 8, align: :left, inline_format: true
    end

    bounding_box([0, cursor], width: 320, height: 10) do
      #stroke_bounds
      text " ", size: 8, align: :left

    bounding_box([20, bounds.top - 10], width: 60, height: 10) do
      #stroke_bounds
      text @view.psheet_currency(@entry.deposit), size: 8, align: :center, style: :bold
    end

    bounding_box([100, bounds.top], width: 10, height: 10) do
      #stroke_bounds
      text " ", size: 8, align: :left
    end

    bounding_box([105, bounds.top], width: 100, height: 10) do
      #stroke_bounds
      text " ", size: 8, align: :left
    end

    bounding_box([210, bounds.top - 10], width: 120, height: 30) do
      #stroke_bounds
      text "<b>#{@entry.particulars}</b>", size: 8, align: :left, inline_format: true
    end
  end
end

    bounding_box([200, bounds.bottom], width: 150) do
      #stroke_bounds
      text " <b>#{@entry.employee.get_fullname} </b>", size: 8, align: :left, inline_format: true
      move_down 4
      text " ", size: 8, align: :center
      move_down 8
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
