class CoopAgreementsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_agreement, only: %i[ show edit update destroy migrate]

  def index
    @agreements = @cooperative.filtered_agreements(params[:agreement_filter])
  end

  def show
    @group_remits_eager = @agreement.group_remits.joins(:anniversary).decorate
    @coop_sf = @agreement.coop_sf
    @cooperative = @agreement.cooperative
    @filtered_anniversaries = @agreement.get_filtered_anniversaries(current_user.userable.try(:coop_branch_id))
    @batch_remits = if current_user.is_mis?
                      @agreement.group_remits.where(type: 'BatchRemit')
                    elsif current_user.is_coop_user?
                      @agreement.group_remits.where(type: 'BatchRemit', coop_branch_id: current_user.userable.coop_branch_id)
                    elsif current_user.is_agent?
                      # agent = current_user.userable
                      # agreements = agent.agreements
                      # @batch_remits = GroupRemit.where(c
                      #   agreement_id: agreements.select(:id),
                      #   type: 'BatchRemit',
                      #   coop_branch_id: @cooperative
                      # )
                      @agreement.group_remits.where(type: 'BatchRemit')
                    end

    # MeiliSearch search for remittances
    if params[:remit_search].present?
      query = params[:remit_search]
      # Search by name, official_receipt, or_no (from cashier_entries)
      ms_results = GroupRemit.search(query, where: { agreement_id: @agreement.id, type: 'Remittance' }, limit: 1000)
      @remittances = ms_results.select { |gr| gr.type == 'Remittance' && gr.agreement_id == @agreement.id }
    else
      @remittances = @agreement.group_remits.where(type: 'Remittance')
    end
    @remit_search = params[:remit_search]
  end

  # GET /agreements/new
  def new
    if Rails.env.development?
      @agreement = @cooperative.agreements.build(description: FFaker::Lorem.paragraph, plan_id: 1)
    else
      @agreement = @cooperative.agreements.build
    end
  end

  # GET /agreements/1/edit
  def edit
  end

  # POST /agreements
  def create
    plan = Plan.find_by(id: agreement_params[:plan_id])
    @agreement = @cooperative.agreements.build(agreement_params)
    @agreement.moa_no = "#{plan.acronym}-Agreement-#{Agreement.count + 1}"

    if @agreement.save
      redirect_to @agreement, notice: 'Agreement was successfully created.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /agreements/1
  def update
    if @agreement.update(agreement_params)
      redirect_to @agreement, notice: 'Agreement was successfully updated.'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /agreements/1
  def destroy
    @agreement.destroy
    redirect_to agreements_url, notice: 'Agreement was successfully destroyed.'
  end

  # def migrate
  #   return redirect_to coop_agreement_path(@agreement), alert: "Please upload the migration file." if params[:file].nil?

  #   import_service = CsvImportService.new(
  #     :gyrt_migration,
  #     params[:file],
  #     @cooperative,
  #     nil,
  #     current_user,
  #     agreement: @agreement
  #   )

  #   @import_result = import_service.import

  #   if @import_result.is_a?(Hash)
  #     added_members_count = @import_result[:added_members_counter]
  #     denied_members_count = @import_result[:denied_members_counter]
  #     added_dependents_count = @import_result[:added_dependents_counter]
  #     denied_dependents_count = @import_result[:denied_dependents_counter]

  #     added_members_message = "<li>#{added_members_count} members added</li>" if added_members_count > 0
  #     denied_members_message = "<li>#{denied_members_count} members denied</li>" if denied_members_count > 0
  #     added_dependents_message = "<li>#{added_dependents_count} dependents added</li>" if added_dependents_count > 0
  #     denied_dependents_message = "<li>#{denied_dependents_count} dependents denied</li>" if denied_dependents_count > 0

  #     notice = [added_members_message, added_dependents_message, denied_members_message, denied_dependents_message].compact.join("")
  #     redirect_to group_remit_path(@group_remit), notice: notice
  #   else
  #     redirect_to group_remit_path(@group_remit), alert: @import_result
  #   end
  # end

  private
  # Use callbacks to share common setup or constraints between actions.
  def set_agreement
    @agreement = Agreement.find(params[:id])
  end

  # Only allow a list of trusted parameters through.
  def agreement_params
    params.require(:agreement).permit(:plan_id, :cooperative_id, :agent_id, :moa_no, :contestability, :nel, :nml, :anniversary_type, :transferred, :transferred_date, :previous_provider, :comm_type,
:claims_fund, :entry_age_from, :entry_age_to, :exit_age)
  end

  def check_userable_type
    unless current_user.userable_type == 'CoopUser' or current_user.userable_type == 'Agent'
      render file: "#{Rails.root}/public/404.html", status: :not_found
    end
  end
end
