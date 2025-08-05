class DisbursementJournalExceptions
    def self.apply(raw_data)
      cv_entries = raw_data.select { |row| row['EntryType'].to_s.strip.upcase == 'CV' }
      jv_entries = raw_data.select { |row| row['EntryType'].to_s.strip.upcase == 'JV' }
  
      filtered_cv = check_voucher_exceptions(cv_entries)
      filtered_jv = journal_voucher_exceptions(jv_entries)
  
      filtered_cv + filtered_jv
    end
  
    # Main CV exception handler
    def self.check_voucher_exceptions(cv_data)
      data = cv_data
  
      data = cv_exclude_debit_cash(data)
  
      data
    end
  
    # Main JV exception handler
    def self.journal_voucher_exceptions(jv_data)
      data = jv_data
  
      # Add JV-specific filters here
      data
    end
  
    # EXCEPTION METHODS for CV
    def self.cv_exclude_debit_cash(data)
        #  Find all references with 'Cash in Bank' in debit account
        refs_to_exclude = data
          .select { |row| row['DebitAccountName'].to_s.downcase.include?('cash in bank') }
          .map { |row| row['Reference'] }
          .uniq
      
        #  Exclude the rows with those references
        data.reject { |row| refs_to_exclude.include?(row['Reference']) }
    end
  
  end
  