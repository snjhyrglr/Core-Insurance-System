class BatchDependentsController < InheritedResources::Base
  before_action :authenticate_user!
  before_action :set_group_remit_batch, only: %i[new create]
  before_action :set_dependent, only: %i[show edit update destroy health_dec approve revert]

  def approve
    @process_coverage = ProcessCoverage.find(params[:process_coverage])

    respond_to do |format|
      if @batch_dependent.batch.denied?
        format.html { redirect_to process_coverage_path(@process_coverage), alert: "Can't approve dependent because principal member is denied!" }
      else
        if @batch_dependent.update_attribute(:insurance_status, 0)
          format.html { redirect_to process_coverage_path(@process_coverage), notice: "Dependent Approved!" }
          format.turbo_stream
        end
      end
    end
  end

  def revert
    @process_coverage = ProcessCoverage.find(params[:process_coverage])
    # @batch = Batch.find(params[:batch])
    respond_to do |format|
      if @batch_dependent.batch.denied?
        format.html { redirect_to process_coverage_path(@process_coverage), alert: "Can't pending dependent because principal member is denied!" }
      else
        if @batch_dependent.update_attribute(:insurance_status, 3)
          format.html { redirect_to process_coverage_path(@process_coverage), notice: "Batch reverted back." }
          format.turbo_stream
        end
      end

    end
  end

  def show
    @dependent = @batch_dependent.member_dependent
  end

  def new
    @batch_dependent = @batch.batch_dependents.new
    @member = @batch.member_details
    @dependents = @member.unselected_dependents(@batch.dependent_ids)

    if params[:error]
      @batch_dependent.errors.add(:base, 'Dependent already exist')
    end
  end

  def show_all
    @title = "List of Dependents"
    @group_remit = GroupRemit.find(params[:group_remit_id])
    @batch = Batch.find(params[:batch_id])
    @dependents = @batch.batch_dependents
  end

  def create
    group_remit = @batch.group_remits.find_by(id: params[:group_remit_id])
    agreement = group_remit.agreement

    begin
      insured_type = initialize_dependent_and_insured_type
    rescue NoMethodError
      return redirect_to group_remit_batch_path(@group_remit, @batch), alert: "Please choose a dependent"
    end

    dependent = @batch_dependent.member_dependent
    dependent_agreement_benefits = @batch_dependent.find_agreement_benefit(dependent.relationship.upcase)

    unless dependent_agreement_benefits.present?
      dependent_agreement_benefits = agreement.agreement_benefits.find_by(insured_type: insured_type)
    end

    if dependent_agreement_benefits.blank?
      return redirect_to group_remit_batch_path(@group_remit, @batch), alert: "No benefit found for #{dependent.relationship.downcase} dependents. Please contact your customer service for assistance."
    end


    # model/concerns/calculate.rb
    @batch_dependent.set_premium_and_service_fees(dependent_agreement_benefits, group_remit)

    if dependent.age < @batch_dependent.agreement_benefit.min_age or dependent.age > @batch_dependent.agreement_benefit.max_age

      # return redirect_to group_remit_path(@group_remit), alert: "Member age must be between #{@batch.agreement_benefit.min_age.to_i} and #{@batch.agreement_benefit.max_age.to_i} years old."
      @batch_dependent.insurance_status = :denied
      if dependent.age > @batch_dependent.agreement_benefit.max_age
        @batch_dependent.batch_remarks.build(remark: "Member age is over the maximum age limit of the plan.", status: :denied, user_type: current_user.userable_type, user_id: current_user.userable.id)
      else
        @batch_dependent.batch_remarks.build(remark: "Member age is below the minimum age limit of the plan.", status: :denied, user_type: current_user.userable_type, user_id: current_user.userable.id)
      end
    end

    if @batch_dependent.save
      redirect_to group_remit_batch_path(@group_remit, @batch)
    else
      redirect_to group_remit_batch_path(@group_remit, @batch), alert: @batch_dependent.errors.full_messages.join(", ")
    end

    if @batch_dependent.denied?
      flash[:alert] = "Dependent denied. Please check the remarks"
    else
      flash[:notice] = "Dependent successfully added"
    end
  end

  def edit
  end

  def update
    @batch_dependent.manual_premium_and_fees(batch_dependent_params[:premium], @group_remit)

    respond_to do |format|
      if @batch_dependent.save!
        format.html {
          redirect_to group_remit_batch_path(@group_remit, @batch), notice: "Premium updated"
        }
      else
        format.html { render :edit, status: :unprocessable_entity }
      end
    end
  end

  def destroy
    if @batch_dependent.destroy!
      redirect_to group_remit_batch_path(@group_remit, @batch), alert: "Dependent removed"
    end
  end

  def accept_all
    @process_coverage = ProcessCoverage.find(params[:process_coverage])
    @batches = @process_coverage.group_remit.batches
    @batch_dependents = BatchDependent.where(batch: @batches.pluck(:id))
    approved_count = 0
    for_approved_count = 0

    @batch_dependents.each do |dep|
      
      if dep.insurance_status == "for_review" || dep.insurance_status == "pending"
        for_approved_count += 1
        # if (18..65).include?(batch.age)
        # if (batch.agreement_benefit.min_age..batch.agreement_benefit.max_age).include?(batch.age)
        
        approved_count += dep.approval_checking
        if dep.age
          dep.update_attribute(:insurance_status, "approved") if dep.valid_health_dec
          approved_count += 1
          # @process_coverage.increment!(:approved_count)
        end
      end
    end
    # redirect_to process_coverage_path(@process_coverage), notice: "Batches have been approved!"
    if approved_count == for_approved_count
      redirect_to process_coverage_path(@process_coverage), notice: "All batches have been approved!"
    elsif approved_count < for_approved_count && approved_count > 0
      redirect_to process_coverage_path(@process_coverage), notice: "#{approved_count} batch(es) have been approved!"
    else
      redirect_to process_coverage_path(@process_coverage), alert: "No batches have been approved!"
    end
  end

  def health_dec
    @dependent = @batch_dependent.member_dependent
    @dependent_health_dec = @batch_dependent.health_declaration
    @group_remit = @batch_dependent.batch.group_remits.find_by(type: "Remittance")
    @questionaires = BatchHealthDec.where(healthdecable: @batch_dependent).where(answerable_type: "HealthDec")
    @subquestions = BatchHealthDec.where(healthdecable: @batch_dependent).where(answerable_type: "HealthDecSubquestion")

    @for_und = params[:for_und]
    # @md = params[:md]

    # # Medical Director Remarks
    # @batch_remark = @batch.batch_remarks.build
    # @batch_status = "test"
    # @batch_status = "MD"
    # @rem_status = :md_reco
    # # @process_coverage = @batch.group_remit.process_coverage
    # @process_coverage = @group_remit.process_coverage

  end

  private
  def batch_dependent_params
    params.require(:batch_dependent).permit(:member_dependent_id, :premium)
  end

  def set_group_remit_batch
    @group_remit = GroupRemit.find(params[:group_remit_id])
    @batch = @group_remit.batches.find(params[:batch_id])
  end

  def set_dependent
    set_group_remit_batch
    @batch_dependent = @batch.batch_dependents.find(params[:id])
  end

  def check_userable_type
    unless current_user.userable_type == "CoopUser" || current_user.userable_type == "Employee"
      render file: "#{Rails.root}/public/404.html", status: :not_found
    end
  end

  def initialize_dependent_and_insured_type
    @batch_dependent = @batch.batch_dependents.new(batch_dependent_params)
    relationship = @batch_dependent.member_dependent.relationship
    insured_type = @batch_dependent.insured_type(relationship)
  end
end
