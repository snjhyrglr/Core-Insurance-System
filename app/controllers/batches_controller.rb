class BatchesController < ApplicationController
  include Container
  include Counter

  before_action :authenticate_user!, :check_userable_type, :set_group_remit_and_agreement
  before_action :set_batch, only: %i[show edit update destroy health_dec revert approve reconsider]

  def import
    import_service = CsvImportService.new(
      :batch,
      params[:file],
      @cooperative,
      @group_remit,
      current_user
    )

    @import_result = import_service.import

    if @import_result.is_a?(Hash)
      added_members_count = @import_result[:added_members_counter]
      denied_members_count = @import_result[:denied_members_counter]
      added_dependents_count = @import_result[:added_dependents_counter]
      denied_dependents_count = @import_result[:denied_dependents_counter]

      added_members_message = "<li>#{added_members_count} members added</li>" if added_members_count > 0
      denied_members_message = "<li>#{denied_members_count} members denied</li>" if denied_members_count > 0
      added_dependents_message = "<li>#{added_dependents_count} dependents added</li>" if added_dependents_count > 0
      denied_dependents_message = "<li>#{denied_dependents_count} dependents denied</li>" if denied_dependents_count > 0

      notice = [added_members_message, added_dependents_message, denied_members_message, denied_dependents_message].compact.join("")
      redirect_to group_remit_path(@group_remit), notice: notice
    else
      redirect_to group_remit_path(@group_remit), alert: @import_result
    end
  end

  def approve_all_without_checking
    @process_coverage = ProcessCoverage.find(params[:process_coverage])
    @batches = @process_coverage.get_batches_not_denied

    @batches.update!(insurance_status: :approved)
    redirect_to @process_coverage, notice: "All batches have been approved!"
  end

  def reconsider

  end

  def revert
    @page = params[:current_page]
    @process_coverage = ProcessCoverage.find(params[:process_coverage])
    # @batch = Batch.find(params[:batch])
    respond_to do |format|
      if @batch.update_attribute(:insurance_status, 3)
        format.html { redirect_to process_coverage_path(@process_coverage, p_batch: @page), notice: "Batch reverted back." }
        format.turbo_stream
      end
    end
  end

  def approve
    @page = params[:current_page]
    @process_coverage = ProcessCoverage.find(params[:process_coverage])

    respond_to do |format|
      if @batch.update_attribute(:insurance_status, 0)
        format.html { redirect_to process_coverage_path(@process_coverage, p_batch: @page), notice: "Batch Approved!" }
        format.turbo_stream
      end
    end
  end

  def health_dec
    @batch = case params[:batch_type]
    when "LoanInsurance::Batch"
      LoanInsurance::Batch.find(params[:id])
    else
      Batch.find(params[:id])
    end
    @coop_member = @batch.coop_member

    b = @batch.health_declaration.present? ? @batch : @coop_member.loan_batches.pluck(:id)
    @pagy, @batch_remarks = pagy(@batch.remarks, items: 2, params: { active_tab: "stars" })

    @member = @batch.member_details
    @batch_health_dec = @batch.health_declaration.present? ? @batch.health_declaration : @batch.coop_member.batch_health_decs
    @group_remit = GroupRemit.find(params[:group_remit_id]).decorate
    @questionaires = BatchHealthDec.where(healthdecable: b).where(answerable_type: "HealthDec")
    @subquestions = BatchHealthDec.where(healthdecable: b).where(answerable_type: "HealthDecSubquestion")

    @for_und = params[:for_und]
    @md = params[:md]
    # Medical Director Remarks
    @batch_remark = @batch.batch_remarks.build
    # @batch_status = "test"
    @batch_status = "MD"
    @rem_status = :md_reco
    # @process_coverage = @batch.group_remit.process_coverage
    @process_coverage = @group_remit.process_coverage
  end

  def all_health_decs
    @group_remit = GroupRemit.find(params[:group_remit_id])
    @batches_o = @group_remit.batches
    # @batches = case @batches_o.first.class.name
    # when "LoanInsurance::Batch"
    #   @group_remit.loan_batches.joins(:batch_health_decs).distinct
    # else
    #   @group_remit.batches.joins(:batch_health_decs).distinct
    # end
    @batches = @group_remit.batches.joins(:batch_health_decs).distinct
  end

  def index
    @pagy, @batches = pagy(@group_remit.batches, items: 10)
  end

  def approve_all
    @process_coverage = ProcessCoverage.find(params[:process_coverage])
    @batches = @process_coverage.group_remit.batches
    approved_count = 0
    for_approved_count = 0

    @batches.each do |batch|

      if batch.insurance_status == "for_review" || batch.insurance_status == "pending"
        for_approved_count += 1
        # if (18..65).include?(batch.age)
        if (batch.agreement_benefit.min_age..batch.agreement_benefit.max_age).include?(batch.age)
          # if batch.valid_health_dec
            # batch.update_attribute(:insurance_status, "approved") if batch.valid_health_dec
          batch.update_attribute(:insurance_status, "approved")
          # @process_coverage.increment!(:approved_count)
          approved_count += 1
          # end
        end
      end
    end

    if approved_count == for_approved_count
      redirect_to process_coverage_path(@process_coverage), notice: "All batches have been approved!"
    elsif approved_count < for_approved_count && approved_count > 0
      redirect_to process_coverage_path(@process_coverage), notice: "#{approved_count} batch(es) have been approved!"
    else
      redirect_to process_coverage_path(@process_coverage), alert: "No batches have been approved!"
    end


  end

  def show
    # group_remit = @batch.group_remits.first
    @batch_member = @batch.coop_member
    @effectivity_date = @batch.effectivity_date
    @expiry_date = @batch.expiry_date
    @beneficiaries = @batch.batch_beneficiaries
    @dependents = @batch.batch_dependents
  end

  def new
    @coop_members = current_user.is_mis? ? @cooperative.coop_members : @cooperative.unselected_coop_members(@agreement.group_remits.unselected_member_ids)
    @allowed_members = @coop_members - CoopMember.with_coverages(@agreement)
    @batch = @group_remit.batches.new
  end

  def create
    return redirect_to group_remit_path(@group_remit), alert: "Please choose an effectivity date." if params[:batch][:effectivity_date].empty?
    return redirect_to group_remit_path(@group_remit), alert: "Please choose an expiry date." if (@agreement.anniversary_type.downcase == 'multiple' || !@agreement.plan.acronym.upcase.include?("GYRT")) && params[:batch][:expiry_date].empty?
    return redirect_to group_remit_path(@group_remit), alert: "Please choose an option." if (@agreement.plan.acronym == "GYRTFR" || @agreement.plan.acronym == "SIP" || @agreement.plan.acronym == "GBLISS") && params[:batch][:rank].empty?

    @coop_members = @cooperative.coop_member_details
    @batch = @group_remit.batches.new(batch_params)
    @batch.creator_id = current_user.id
    @batch.creator_type = current_user.userable.class.name
    coop_member = @batch.coop_member

    begin
      member = coop_member.member
    rescue NoMethodError => e # if member is not found
      return redirect_to group_remit_path(@group_remit), alert: "Member not found"
    end

    # if @agreement.plan.acronym == "SII"
    #   Batch.process_batch(
    #     @batch,
    #     @group_remit,
    #     batch_params[:rank],
    #     0,
    #     params[:batch][:savings_amount]
    #   )
    # else
    encoded_prem = params.dig(:batch, :encoded_premium).presence&.to_f # convert and return the string to float and return nil if it is empty
    Batch.process_batch(
      @batch,
      @group_remit,
      batch_params[:rank],
      encoded_prem
    )
    # end

    begin

      # unless @agreement.plan.acronym == "SII"

      if member.age(@group_remit.effectivity_date) < @batch.agreement_benefit.min_age or member.age(@group_remit.effectivity_date) > @batch.agreement_benefit.max_age

        # return redirect_to group_remit_path(@group_remit), alert: "Member age must be between #{@batch.agreement_benefit.min_age.to_i} and #{@batch.agreement_benefit.max_age.to_i} years old."
        @batch.insurance_status = :denied
        if @batch.recent? # for NEW
          if member.age(@group_remit.effectivity_date) > @batch.agreement_benefit.max_age
            @batch.batch_remarks.build(remark: "Member(#{@batch.status}) age is over the maximum age limit of the plan.", status: :denied, user_type: current_user.userable_type, user_id: current_user.userable.id)
          else
            @batch.batch_remarks.build(remark: "Member age is below the minimum age limit of the plan.", status: :denied, user_type: current_user.userable_type, user_id: current_user.userable.id)
          end
        else
          # FOR RENEWAL
          if member.age(@group_remit.effectivity_date) > @batch.agreement_benefit.exit_age
            @batch.batch_remarks.build(remark: "Member(#{@batch.status}) age is over the maximum age limit of the plan.", status: :denied, user_type: current_user.userable_type, user_id: current_user.userable.id)
          end
        end
      end

      # end


      # raise 'errors'
      respond_to do |format|
        if @batch.save!
          @group_remit.batches << @batch

          # premiums_and_commissions
          containers # controller/concerns/container.rb
          counters  # controller/concerns/counter.rb

          format.html {
            redirect_to group_remit_path(@group_remit)
            if @batch.denied?
              flash[:alert] = "Member denied. Please check the denied remarks."
            else
              flash[:notice] = "Member successfully added."
            end
          }
        end
      end
    rescue NoMethodError => e
      return redirect_to group_remit_path(@group_remit), alert: e# .message
    rescue ActiveRecord::RecordInvalid => e
      return redirect_to group_remit_path(@group_remit), alert: e# .message.gsub!(/\AValidation failed:\s?/, '')
    end

  end

  def edit
    # @coop_members = @cooperative.coop_member_details
    @process_coverage = ProcessCoverage.find(params[:pc_id]) if params[:pc_id].present?
  end

  def update
    if current_user.is_und?
      @process_coverage = ProcessCoverage.find(batch_params[:pc_id])
      @batch.update(batch_params.except(:pc_id))

      initial_prem = @batch.premium
      @batch.set_premium_and_service_fees(@batch.agreement_benefit, @process_coverage.group_remit)
      @batch.save!
      
      if initial_prem != @batch.premium
        @batch.batch_remarks.create!(remark: "Recomputed premium from #{initial_prem} to #{@batch.premium}", user: current_user.userable, status: :cov_adjust)
      end
    else
      @batch.manual_premium_and_fees(batch_params[:premium], @group_remit)
    end

    @batch.editor_type = current_user.userable.class.name
    @batch.editor_id = current_user.id

    respond_to do |format|
      if @batch.save!

        format.html {
          if current_user.is_und?
            redirect_to process_coverage_path(@process_coverage), notice: "Coverage updated"
          else
            redirect_to coop_agreement_group_remit_path(@agreement, @group_remit), notice: "Premium updated"
          end
        }
      else
        format.html { render :edit, status: :unprocessable_entity }
      end
    end
  end

  def destroy_batches
    if @batch.destroy_all
      redirect_to coop_agreement_group_remit_remittances_path(@group_remit.coop_agreement_id, @group_remit.id), alert: "Members cleared"
    else
      redirect_to coop_agreement_group_remit_remittances_path(@group_remit.coop_agreement_id, @group_remit.id), alert: "Failed to clear members"
    end
  end

  def destroy
    agreement = @batch.group_remits[0].agreement
    coop_member = @batch.coop_member
    agreement_member = agreement.agreements_coop_members.find_by(coop_member_id: coop_member.id)

    @batch.batch_group_remits.destroy_all
    agreement.coop_members.delete(coop_member) if @batch.recent?
    respond_to do |format|

      if @batch.destroy

        if params[:reconsider].present? && params[:reconsider]
          @group_remit.process_coverage.update(status: :reconsiderations_processed)
        end

        # premiums_and_commissions
        containers # controller/concerns/container.rb
        counters  # controller/concerns/counter.rb
        # delete_associated_batches
        format.html {
          redirect_to group_remit_path(@group_remit), alert: "Member removed"
        }
      else
        format.html {
          redirect_to group_remit_batch_path(@group_remit, @batch), alert: "Unable to destroy batch."
        }
      end

    end
  end

  def modal_remarks
    @batch = Batch.find(params[:id])
  end

  # def terminate_insurance

  # end

  private
  def batch_params
    params.require(:batch).permit(
      :pc_id,
      :effectivity_date,
      :expiry_date,
      :rank,
      :duration,
      :active,
      :coop_sf_amount,
      :agent_sf_amount,
      :status,
      :premium,
      :terms,
      :reference_no,
      :coop_member_id,
      batch_dependents_attributes: [
        :member_dependent_id,
        :beneficiary,
        :_destroy
      ]
    )
  end

  def set_group_remit_and_agreement
    @group_remit = GroupRemit.find_by(id: params[:group_remit_id])
    @agreement = @group_remit.agreement
  end

  def set_batch
    set_group_remit_and_agreement
    @batch = @group_remit.batches.find_by(id: params[:id])
  end

  # def premiums_and_commissions
  #   # @gross_premium = @group_remit.gross_premium
  #   # @total_coop_commission = @group_remit.total_coop_commissions
  #   # @total_agent_commission = @group_remit.total_agent_commissions
  #   # @net_premium = @group_remit.net_premium
  # end

  def check_userable_type
    unless current_user.userable_type == "CoopUser" || current_user.userable_type == "Employee" || current_user.userable_type == "Agent"
      render file: "#{Rails.root}/public/404.html", status: :not_found
    end
  end

  def delete_associated_batches
    agreement = @batch.group_remits[0].agreement
    coop_member = @batch.coop_member
    agreement.coop_members.delete(coop_member) if @batch.status == "recent"
    @batch.batch_group_remits.destroy_all
  end

end
