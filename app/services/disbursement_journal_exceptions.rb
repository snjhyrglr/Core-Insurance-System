class DisbursementJournalExceptions
  def self.apply(raw_data)
    cv_entries = raw_data.select { |row| row['EntryType'].to_s.strip.upcase == 'CV' }
    jv_entries = raw_data.select { |row| row['EntryType'].to_s.strip.upcase == 'JV' }
  
    filtered_cv, refs_cv = check_voucher_exceptions(cv_entries)    # returns [kept_rows, refs_to_exclude]
    filtered_jv, refs_jv = journal_voucher_exceptions(jv_entries)  # same
  
    { data: filtered_cv + filtered_jv, excluded_refs: refs_cv + refs_jv }
  end
  

  # Main CV exception handler
  def self.check_voucher_exceptions(cv_data)
    data, refs = cv_exclude_debit_cash(cv_data)
    [data, refs]
  end

  # Main JV exception handler
  def self.journal_voucher_exceptions(jv_data)
    data, refs = jv_exclude_debit_cash(jv_data)
    [data, refs]
  end

  # EXCEPTION METHODS for CV
  def self.cv_exclude_debit_cash(data)
    refs_to_exclude = data
      .select { |row| row['DebitAccountName'].to_s.downcase.include?('cash in bank') }
      .map { |row| row['Reference'] }
      .uniq

    kept_rows = data.reject { |row| refs_to_exclude.include?(row['Reference']) }

    [kept_rows, refs_to_exclude]
  end

  def self.jv_exclude_debit_cash(data)
    refs_to_exclude = data
      .select { |row| row['DebitAccountName'].to_s.downcase.include?('cash in bank') }
      .map { |row| row['Reference'] }
      .uniq

    kept_rows = data.reject { |row| refs_to_exclude.include?(row['Reference']) }

    [kept_rows, refs_to_exclude]
  end
end
