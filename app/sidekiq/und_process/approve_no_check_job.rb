class UndProcess::ApproveNoCheckJob
  include Sidekiq::Job

  def perform(process_coverage_id)
    process_coverage = ProcessCoverage.find(process_coverage_id)
    batches = process_coverage.get_batches_not_denied.where.not(insurance_status: :pending)

    batches.update!(insurance_status: :approved)

    approved_count = batches.approved.count

    Rails.logger.info "Batches processing completed: #{approved_count} approved."
  end

end
