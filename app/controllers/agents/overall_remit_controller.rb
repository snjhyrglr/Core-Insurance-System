class Agents::OverallRemitController < ApplicationController
  before_action :authorize_agent!

  def index
    @agent = current_user.userable
    @fiscal_years = FiscalYear.all

    region = session[:region]

    session[:selected_year] = params[:selected_year] if params[:selected_year].present?
    session[:selected_year] ||= Time.now.year
    @selected_year = session[:selected_year]
    @selected_fiscal_year = FiscalYear.find_by(name: @selected_year.to_i)


    @agreements = @agent.agreements.joins(:cooperative, :targets)
                                  .where(agent: @agent)
                                  .where(cooperatives: { geo_region_id: region })
                                  .distinct

    @group_remits = GroupRemit.where(agreement: @agreements).where("or_date IS NULL OR EXTRACT(YEAR FROM or_date) = ?", @selected_year).order(date_submitted: :desc)

    group_remits_scope = GroupRemit.where(agreement: @agreements)
    .where(
      "(or_date IS NOT NULL AND EXTRACT(YEAR FROM or_date) = ?) 
      OR (or_date IS NULL AND date_submitted IS NOT NULL AND EXTRACT(YEAR FROM date_submitted) = ?)",
      @selected_year, @selected_year
    )

    @q = group_remits_scope.ransack(params[:q])

    @pagy, @group_remits = pagy(@q.result, items: params[:items] || 10)

  end

  def pending_remits 
    @agent = current_user.userable
    @fiscal_years = FiscalYear.all

    region = session[:region]

    session[:selected_year] = params[:selected_year] if params[:selected_year].present?
    session[:selected_year] ||= Time.now.year
    @selected_year = session[:selected_year]
    @selected_fiscal_year = FiscalYear.find_by(name: @selected_year.to_i)


    @agreements = @agent.agreements.joins(:cooperative, :targets)
                                  .where(agent: @agent)
                                  .where(cooperatives: { geo_region_id: region })
                                  .distinct

    @group_remits = GroupRemit.where(agreement: @agreements)
                              .where("(or_date IS NULL AND EXTRACT(YEAR FROM date_submitted) = ?) OR EXTRACT(YEAR FROM or_date) = ?", @selected_year, @selected_year)
                              .order(date_submitted: :desc)

    group_remits_scope = GroupRemit.where(agreement: @agreements)
                                  .where.not(status: :paid)
                                  .where("(or_date IS NULL AND EXTRACT(YEAR FROM date_submitted) = ?) OR EXTRACT(YEAR FROM or_date) = ?", @selected_year, @selected_year)
                                  .order(date_submitted: :desc)

    @pagy, @group_remits = pagy(group_remits_scope, items: params[:items] || 10)
  end

  private

  def authorize_agent!
    authenticate_agent
  end

  def authenticate_agent
    return if current_user.userable_type == 'Agent'

    render json: { error: "Unauthorized" }, status: :unauthorized
  end
end
