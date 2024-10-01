module SpreadsheetReader
  extend ActiveSupport::Concern

  included do
    private

    def check_missing_headers(sheet_name, expected_headers, actual_headers)
      missing_headers = expected_headers - actual_headers
      if missing_headers.any?
        return "The following headers are missing in #{sheet_name}: #{missing_headers.join(', ')}"
      end

      nil
    end

    def extract_headers(spreadsheet, sheet_name, row_number=1)
      begin
        spreadsheet.sheet(sheet_name).row(row_number).compact.map(&:strip)
      rescue RangeError
        return nil
      end
    end

    def parse_file(sheet_name, header_search=nil)
      @spreadsheet.sheet(sheet_name).parse(headers: true, header_search:  [/#{header_search}/]).delete_if { |row| row.all?(&:blank?) }
    end

    def update_progress(total, processed)
      @progress_tracker.update(progress: (processed.to_f / total.to_f) * 100)
    end
  end
end
