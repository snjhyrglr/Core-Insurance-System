module BatchesLoader
  extend ActiveSupport::Concern

  included do
    def load_batches
      for_invoice_batches = @group_remit.batches.where.missing(:invoice)
      batches = current_user.is_treasurer? ? for_invoice_batches.approved.or(for_invoice_batches.reconsidered) : @group_remit.batches

      batches_eager_loaded = batches.includes(
        {coop_member: :member, batch_dependents: :member_dependent, batch_beneficiaries: :member_dependent},
        :batch_health_decs,
        :agreement_benefit
      )

      if params[:batch_filter].present?
        @f_batches = batches_eager_loaded.filter_by_member_name(params[:batch_filter].upcase).order(created_at: :desc)
      elsif params[:batch_beneficiary_filter].present?
        @f_batches = @group_remit.batches_without_beneficiaries.order(created_at: :desc)
      elsif params[:batch_health_dec_filter].present?
        @f_batches = @group_remit.batches_without_health_dec.order(created_at: :desc)
      elsif params[:incorrect_premiums].present?
        @f_batches = @group_remit.batches_with_incorrect_prem.order(created_at: :desc)
      elsif params[:rank_filter].present?
        @f_batches = @group_remit.batches.joins(:agreement_benefit).where(agreement_benefits: params[:rank_filter])
      elsif params[:insurance_status].present?
        @f_batches = batches_eager_loaded.where(insurance_status: params[:insurance_status].to_sym)
      elsif params[:without_prem].present?
        @f_batches = @group_remit.batches.where(premium: 0)
      elsif params[:for_correction].present?
        @f_batches = @group_remit.batches_for_correction.order(created_at: :desc)
      else
        @f_batches = batches_eager_loaded
      end
      if params[:substandard].present?
        @f_batches = batches_eager_loaded.where(substandard: true)
      end
    end

    def paginate_batches
      @pagy, @batches = pagy(@f_batches.order(created_at: :desc), items: 10)
    end
  end

end
