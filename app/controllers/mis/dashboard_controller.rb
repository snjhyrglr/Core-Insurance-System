class Mis::DashboardController < ApplicationController
  # def index
  #   @encoded = GroupRemit.mis_entries
  #   @not_encoded = Treasury::CashierEntry.for_mis_encoding
  #   @transmitted = TransmittalOr.with_mis_transmittals
  #   @untransmitted_invoices = GroupRemit.mis_entries.untransmitted
  #   @lppi_encoded = LoanInsurance::Batch.get_lppi_batches_count(current_user.id)
  #   @gyrt_encoded = Batch.get_gyrt_encoded(current_user.id)
  # end

  def view_ors
    @type = params[:t]
    @filtered_ors = invoices_by_type(@type)
    # @pagy_ors, @filtered_ors = pagy(searched_invoices(invoices, @type), items: 25)
  end

  def user_ors
    @type = params[:t]
    invoices = invoices_by_type(@type).where(mis_user: current_user.id)
    @pagy_ors, @filtered_ors = pagy(searched_invoices(invoices, @type), items: 25)
  end

  private

  def searched_invoices(invoices, type)
    if params[:search].present?
      if type == "ne"
        filtered_ors = invoices.where(or_no: params[:search])
      else
        filtered_ors = invoices.joins(:cashier_entries).where(cashier_entries: {or_no: params[:search]})
      end
    else
      filtered_ors = invoices
    end
  end

  def invoices_by_type(type)
    case type
      when 'enc'
        GroupRemit.mis_entries
      when 'nt'
        binding.pry
        GroupRemit.mis_entries(params[:e])
                  .untransmitted
                  .encoded_within_date_range(params[:date_from], params[:date_to])
      when 'ne'
        initial_ors = Treasury::CashierEntry.for_mis_encoding(params[:e])
                                            .within_date_range(params[:date_from], params[:date_to])
                                            .by_branch(Branch.find_by(branch_code: params[:branch]))
   end
  end
end
