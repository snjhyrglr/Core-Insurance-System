class UndProcess::ApproveAllJob
  include Sidekiq::Job
  
    def perform(process_coverage_id)
      process_coverage = ProcessCoverage.find(process_coverage_id)
      batches = process_coverage.group_remit.batches
      approved_count = 0
      for_approved_count = 0
  
      batches.each do |batch|
        if batch.insurance_status == "for_review" || batch.insurance_status == "pending"
          for_approved_count += 1
          # if (18..65).include?(batch.age)
          # if (batch.agreement_benefit.min_age..batch.agreement_benefit.max_age).include?(batch.age)
          if batch.get_rate_age_range
            if batch.valid_health_dec && batch.regular?
              batch.update_attribute(:insurance_status, "approved") if batch.valid_health_dec
              approved_count += 1
            end
            # @process_coverage.increment!(:approved_count)
  
          end
        end
      end
      
      Rails.logger.info "Batches processing completed: #{approved_count}/#{for_approved_count} approved."
    end
end