class LoanInsuranceBatchPresenter
  include ApplicationHelper
  include ActionView::Helpers::NumberHelper

  def initialize(batches, current_user = nil)
    @batches = batches.is_a?(Array) ? batches.first.class.where(id: batches.pluck(:id)) : batches
    @current_user = current_user
  end

  #* Multiple Batches Computation *#
  def total_gross_premium
    if @current_user&.is_coop_user? && !@current_user&.userable&.admin?
      to_curr(@batches).sum(:system_premium)
    else
      to_curr(@batches.total_premium)
    end
  end

  def total_unused_premium
    to_curr(@batches.get_unused_premiums(@current_user))
  end

  def total_coop_service_fee
    to_curr(@batches.compute_coop_commission)
  end

  def total_denied_premium
    to_curr(@batches.get_denied_principal_premiums)
  end

  def total_excess_premium
    to_curr(@batches.total_excess_premium)
  end

  def total_net_premium
    # if @current_user&.is_coop_user? && !@current_user&.userable&.admin?
    #   coop = @current_user.userable.cooperative

    #   if coop.consolidated_remittance
    #     gross = @batches.sum(:system_premium)
    #     denied = @batches.get_denied_principal_premiums
    #     coop_sf = @batches.compute_coop_commission
    #     net = gross - denied - coop_sf

    #     to_curr(net)
    #   else
    #     to_curr(@batches.compute_net_premium)
    #   end

    # else
    #   to_curr(@batches.compute_net_premium)
    # end

    gross = if @current_user&.is_coop_user? && !@current_user&.userable&.admin?
              @batches.sum(:system_premium)
            else
              @batches.total_premium
            end

    unused = @batches.get_unused_premiums(@current_user)
    coop_sf = @batches.compute_coop_commission

    net = gross.round(2) - unused.round(2) - coop_sf.round(2)
    to_curr(net)
  end

  #* Single Batch *#
  def loan_amount
    to_curr(@batches.loan_amount)
  end

  def premium
    to_curr(@batches.premium)
  end

  def premium_due
    to_curr(@batches.premium_due)
  end

  def coop_sf_amount
    to_curr(@batches.coop_sf_amount)
  end

  def unused
    to_curr(@batches.unused)
  end

  def excess
    to_curr(@batches.excess)
  end

  def net_premium
    to_curr(@batches.premium_due.to_d.round(2) - @batches.coop_sf_amount.to_d.round(2))
  end

  def system_premium
    to_curr(@batches.system_premium)
  end

  def system_unused
    to_curr(@batches.system_unused)
  end

  def adjusted_coverage
    to_curr(@batches.adjusted_cov)
  end

  def adjusted_premium
    to_curr(@batches.adjusted_prem)
  end

  def adjusted_premium_due
    to_curr(@batches.adjusted_premium_due)
  end

  def adjusted_coop_sf
    to_curr(@batches.adjusted_coop_sf)
  end

  def adjusted_unuse
    to_curr(@batches.adjusted_unuse)
  end

  def adjusted_net_premium
    to_curr(@batches.adjusted_premium_due.round(2) - @batches.adjusted_coop_sf.round(2))
  end
end
