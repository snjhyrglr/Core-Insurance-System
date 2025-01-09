class PdfGeneratorService
  ROBOTO_FONT_PATH = 'app/assets/fonts/Roboto/Roboto-Regular.ttf'
  ROBOTO_BOLD_FONT_PATH = 'app/assets/fonts/Roboto/Roboto-Bold.ttf'

  def initialize(process_coverages=nil, transmittal=nil)
    @pdf = Prawn::Document.new
    @document_width = @pdf.bounds.width # width of the document
    @pdf.font_families.update(
      'roboto' => {
        normal: ROBOTO_FONT_PATH,
        bold: ROBOTO_BOLD_FONT_PATH
      }
    )

    @transmittal = transmittal
    @process_coverages = process_coverages
    @current_user = @transmittal.user.userable
  end

  def header
    status_results = [%w[15 3 5 4 3], %w[TESTS FAILED PASSED BLOCKED UNKNOWN]]
    text_colors = { 1 => "C8102F", 2 => "83BC41", 3 => "FDB357", 4 => "BBBBBB" }

    header_table = @pdf.make_table(status_results) do |table|
      table.row(0).font_style = :bold
      table.row(0).font = 'roboto'

      header_status_rows = [0, 1]
      header_status_rows.each do |row_index|
        text_colors.each do |column_index, color|
          table.row(row_index).column(column_index).style(text_color: color)
        end
      end

      table.row(0..1).border_width = 0
      table.row(0..1).column(0).border_width = 1
      table.row(0..1).column(0).border_color = 'c0c5ce'
      table.row(0..1).column(0).borders = [:right]
      table.row(0).size = 17
      table.row(1).size = 11
    end

    header_column_widths = [@document_width * 2 / 3, @document_width * 1 / 3]
    header_title_data = [[@transmittal.code]]
    header_title_options = {
      column_widths: [@document_width],
      row_colors: ['EDEFF5'],
      cell_style: {
        border_width: 0,
        padding: [15, 12, 1, 20],
        size: 20,
        font: 'roboto',
        font_style: :normal
      }
    }

    @pdf.table(header_title_data, header_title_options)
    @pdf.move_down 20

  end

  def mid_section
    # mid_section_data = [['General', '', ''], ['Start time:', 'Duration:', 'Executed by:'],
    #           ["Apr 7, 2020 \n 10:33:57", '15m 9s', 'z-automation-sayvr@perfectmobile.com']]

    # mid_section_options = {
    #   width: @document_width,
    #   row_colors: ['ffffff'],
    #   cell_style: {
    #     border_width: 0,
    #     borders: [:bottom],
    #     border_color: 'c9ced5',
    #     padding: [10, 15]
    #   }
    # }

    # @pdf.table(mid_section_data, mid_section_options) do |table|
    #   table.row(0).border_width = 0.5
    #   table.row(1).text_color = '888892'
    #   table.row(0).padding = [10, 15]
    #   table.row(2).size = 11
    # end
  end

  def result_section
    report_header = ['O.R. No.', 'O.R. Date' 'Cooperative', 'Plan', 'Count']
    report_data = [report_header]
    data_count = @process_coverages.count

    @process_coverages.each do |record|
      or_no = record.get_or_number.nil? ? "-" : record.get_or_number
      or_date = record.get_or_date.nil? ? "-" : record.get_or_date
      coop = record.group_remit&.agreement&.cooperative.name
      plan = record.group_remit&.agreement&.plan&.acronym
      count = record.group_remit&.batches.count

      report_data += [[
        or_no, or_date, coop, plan, count
    ]]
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
      border_color: 'c9ced5'
     }
    }


    @pdf.table(report_data, report_data_options) do |table|
    test_status = table.rows(1..-1).column(-1)

      # table.row(0..1).border_width = 0.5
      table.row(0).column(2).size = 11
      table.row(0).background_color = 'EDEFF5'
      # table.row(1..-1).column(1..2).align = :center
      # table.row(1).text_color = '465579'
      table.row(0).size = 10
      table.row(1..data_count).size = 9
      table.row(1..-1).padding = [10, 15]
      table.row(0).padding = [7, 15]
      table.column(1).width = 200
    end
  end

  def signatories
    @pdf.move_down 50

    @pdf.font_size(10) { @pdf.text "Prepared by:", inline_format: true}

    @pdf.move_down 10

    @pdf.font_size(10) { @pdf.text "<b>#{@current_user.signed_fullname}</b>", inline_format: true}
    @pdf.move_down 5
    @pdf.font_size(8) { @pdf.text "<i>#{@current_user.designation}</i>", inline_format: true }

  end

  def generate_pdf
    header
    # mid_section
    result_section
    signatories
    @pdf.render
  end
end
