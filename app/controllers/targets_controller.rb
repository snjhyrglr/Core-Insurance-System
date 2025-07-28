class TargetsController < ApplicationController
  before_action :set_target, only: %i[ show edit update destroy ]

  # GET /targets
  def index
    set_index_variables
    build_search_results
  end

  def reindex
    Target.reindex!
    
    redirect_back(fallback_location: targets_path, notice: 'Targets reindexed.')
  end

  # GET /targets/1
  def show
  end

  # GET /targets/new
  def new
    @target = Target.new
  end

  # GET /targets/1/edit
  def edit
  end

  # POST /targets
  def create
    @target = Target.new(target_params)
    @target.territory = @target.geo_region.branch.territory
    if @target.save
      redirect_to targets_url, notice: "Target was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /targets/1
  def update
    @target.territory = @target.geo_region.branch.territory
    if @target.update(target_params)
      redirect_to targets_url, notice: "Target was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /targets/1
  def destroy
    @target.destroy
    redirect_to targets_url, notice: "Target was successfully destroyed.", status: :see_other
  end

  # POST /targets/reindex
  def reindex
    Target.reindex!
    redirect_back(fallback_location: targets_path, notice: 'Targets reindexed.')
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_target
      @target = Target.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def target_params
      params.require(:target).permit(:agent_id, :plan_id, :geo_region_id, :territory_id, :fiscal_year_id, :amount)
    end

    def set_index_variables
      @search = params[:search]
      @agent_id = params[:agent_id]
      @plan_id = params[:plan_id]
      @geo_region_id = params[:geo_region_id]
      @territory_id = params[:territory_id]
      @fiscal_year_id = params[:fiscal_year_id]
      @amount_min = params[:amount_min]
      @amount_max = params[:amount_max]
    end

    def build_search_results
      if search_params_present?
        handle_search
      else
        # Default pagination without search
        @pagy, @targets = pagy(Target.includes(:agent, :plan, :geo_region, :territory, :fiscal_year).order(:created_at), items: 20)
      end
    end

    def handle_search
      begin
        meilisearch_results = Target.pagy_search(search_term, search_options)
        if meilisearch_results.nil?
          # Fallback to empty result set if search fails
          @pagy, @targets = pagy(Target.none, items: 20)
        else
          @pagy, @targets = pagy_meilisearch(meilisearch_results, items: 20)
        end
      rescue StandardError => e
        Rails.logger.error "Meilisearch error in handle_search: #{e.message}"
        @pagy, @targets = pagy(Target.none, items: 20)
      end
    end

    def search_term
      @search_term ||= @search.present? ? @search : '*'
    end

    def search_options
      options = {
        sort: ['created_at:desc'],
        limit: 100000  # Set high limit to get many more records
      }
      options[:filter] = filter_string if filter_string.present?
      options
    end

    def filter_string
      @filter_string ||= build_filters.join(' AND ')
    end

    def build_filters
      filters = []
      filters << "agent_id = #{@agent_id}" if @agent_id.present?
      filters << "plan_id = #{@plan_id}" if @plan_id.present?
      filters << "geo_region_id = #{@geo_region_id}" if @geo_region_id.present?
      filters << "territory_id = #{@territory_id}" if @territory_id.present?
      filters << "fiscal_year_id = #{@fiscal_year_id}" if @fiscal_year_id.present?
      filters << "amount >= #{@amount_min}" if @amount_min.present?
      filters << "amount <= #{@amount_max}" if @amount_max.present?
      filters.compact.reject(&:blank?)
    end

    def search_params_present?
      @search.present? || @agent_id.present? || @plan_id.present? || @geo_region_id.present? || 
      @territory_id.present? || @fiscal_year_id.present? || @amount_min.present? || @amount_max.present?
    end

    # Helper method for view
    helper_method :search_params_present?
end
