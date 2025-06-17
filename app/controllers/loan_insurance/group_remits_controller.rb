  class LoanInsurance::GroupRemitsController < ApplicationController
    include BatchesLoader
    include CsvGenerator

    before_action :set_agreement, only: %i[index new create show sii_index]
    before_action :set_group_remit, only: %i[submit show destroy destroy_batches lppi_summary revert_selected deny_selected mis_return recompute]

 def index
  # Ensure an agreement ID is present in the search parameters
  agreement_id = params[:q]&.[](:a).present? ? params[:q][:a] : params[:a]

  # Find the agreement and its associated cooperative
  @agreement ||= Agreement.find(agreement_id)
  @cooperative = @agreement.cooperative

  @consolidated_process = @cooperative.consolidated_remittance?

  # Get loan remittances for the agreement, ordered by creation date
  loan_remittances = @agreement.group_remits.loan_remits.order(created_at: :desc)

  if @consolidated_process
    if current_user.is_coop_user?
      coop_id = current_user.userable.cooperative_id
      admin_user = CoopUser.find_by(cooperative_id: coop_id, admin: true)
      @admin_user_acc = admin_user&.user

      # 🛑 Filter for only admin-created group remits if NOT a coop admin
      if !current_user.userable.admin?
        loan_remittances = @agreement.group_remits
                                     .where(creator_id: @admin_user_acc)
                                     .order(created_at: :desc)
        @q = loan_remittances.includes(:reference_receipt).ransack(params[:q])
      else
        @q = loan_remittances.includes(:reference_receipt).ransack(params[:q])
      end
    else
      # ✅ Handle non-coop users (e.g., MIS)
      @q = loan_remittances.includes(:reference_receipt).ransack(params[:q])
    end
  else
    @q = if current_user.is_coop_user? && @agreement.present?
      loan_remittances.where(coop_branch: current_user.userable.coop_branch)
                      .includes(:reference_receipt)
                      .ransack(params[:q])
    else
      loan_remittances.includes(:reference_receipt).ransack(params[:q])
    end
  end

  # Get the results of the search query with distinct values
  @group_remits = @q.result(distinct: true)

  # Get the count of the group remits
  @group_remit_size = @group_remits.size

  # Paginate the group remits for the current page
  @pagy, @group_remits = pagy(@group_remits, items: 10)
end






    def sii_index
      @group_remits = @agreement.group_remits.loan_remits.order(created_at: :desc)
      @group_remit_size = @group_remits.size
      @pagy, @group_remits = pagy(@group_remits, items: 10)
    end

    def lppi_summary
      @batches = @group_remit.get_filtered_batches(params[:type])
      @batches = @batches.where(invoice_id: params[:invoice_id]) if params[:invoice_id].present?

      if @batches.empty?
        redirect_to @group_remit.process_coverage, alert: "No listings to be download."
      else
        if params[:type].present?
          @title = case params[:type]
                      when "under_payment", "under" then "Underpayment List for O.R."
                      when "no_bday" then  "No Bday List for O.R."
                      when "under_age" then  "Under Age List for O.R."
                      when "over_age" then "Over Age List for O.R."
                    end
          deficiency_csv(@batches, "#{@title} #{@group_remit&.official_receipt}", params[:type])
        else
          if @group_remit.process_coverage.present?
            lppi_summary_csv(@batches, "#{@group_remit.name}-#{@group_remit.agreement.plan.acronym}", @group_remit.agreement.unusable, @group_remit.process_coverage)
          else
            lppi_summary_csv(@batches, "#{@group_remit.name}-#{@group_remit.agreement.plan.acronym}", @group_remit.agreement.unusable)
          end
        end
      end
      # generate_csv(data, filename, balance = nil)

    end

    def mis_return
      @process_coverage = @group_remit.process_coverage

      if @group_remit.update_attribute(:status, :pending)
        redirect_to @process_coverage, notice: "Remittance returned to MIS for correction."
      end
    end

    def recompute
      @ctr = @group_remit.batches.recompute(@group_remit.batches, current_user)
  
      if @ctr > 0
        redirect_to @group_remit, notice: "#{@ctr} coverages has been recomputed."
      else
        redirect_to @group_remit, alert: "No coverages has been recomputed."
      end
    end

    def submit
      if @group_remit.batches.empty?
        return redirect_to loan_insurance_group_remit_path(@group_remit), alert: "Unable to submit the list. No enrolled members."
      elsif @group_remit.mis_entry? && @group_remit.is_old_process? && @group_remit.official_receipt.blank?
        return redirect_to loan_insurance_group_remit_path(@group_remit), alert: "Please enter the official receipt number!"
      end

      begin
        ActiveRecord::Base.transaction do
          @group_remit.set_under_review_status
          @group_remit.date_submitted = Date.today

          respond_to do |format|
            if @group_remit.save!
              # @group_remit.create_notification
              @process_coverage = @group_remit.build_process_coverage
              @process_coverage.effectivity = @group_remit.effectivity_date
              @process_coverage.expiry = @group_remit.expiry_date
              # @process_coverage.processor_id  = @group_remit.agreement.emp_agreements.find_by(agreement: @group_remit.agreement, active: true).employee_id
              # @process_coverage.approver_id  = @group_remit.agreement.emp_agreements.find_by(agreement: @group_remit.agreement, active: true).employee.emp_approver.approver_id
              # @process_coverage.team_id = @group_remit.agreement&.team&.id
              @process_coverage.branch = @group_remit.agreement.cooperative&.geo_region&.branch
              @process_coverage.status = :for_process
              @group_remit.batches.where(insurance_status: :encoded).update(insurance_status: :for_review) if @process_coverage.save!
              # raise 'errors'
              if @group_remit.agreement.plan.acronym == "LPPI"
                format.html { redirect_to loan_insurance_group_remit_path(@group_remit), notice: "Group remit submitted" }
              else
                format.html { redirect_to loan_insurance_group_remit_path(@group_remit, p: "sii"), notice: "Group remit submitted" }
              end
            end
          end
        end
      rescue StandardError => e
        # Handle the exception here
        respond_to do |format|
          if @group_remit.agreement.plan.acronym == "LPPI"
            format.html { redirect_to loan_insurance_group_remit_path(@group_remit), alert: e.message }
          else
            format.html { redirect_to loan_insurance_group_remit_path(@group_remit, p: "sii"), alert: e.message }
          end
        end
      end
    end

    def show
      if current_user.is_coop_user? && @group_remit.agreement.cooperative != @cooperative
        return redirect_to(request.referer || authenticated_root_path, alert: "You are not authorized to access that page.")
      end

      @cooperative = @group_remit.agreement.cooperative if @cooperative.nil?
      @batch = @group_remit.batches.build(premium: 0)
      @agreement = @group_remit.agreement if @agreement.nil?

      @consolidated_process = @cooperative.consolidated_remittance?

      # Memoize @coop_members_select_options to avoid repeated computation
      @coop_members_select_options ||= begin
        @coop_members =
        if @consolidated_process
          if current_user.is_coop_user? && current_user.userable.admin?
            @cooperative.coop_members
          elsif current_user.is_coop_user?
            @cooperative.coop_members.where(coop_branch: current_user.userable.coop_branch)
          else
            @cooperative.coop_members
          end
        else
          @cooperative.coop_members
        end

        @coop_members.includes(:coop_branch).map do |member|
          ["#{member} - #{member.coop_branch&.name || 'No Coop Branch'}", member.id]
        end
      end

      load_batches
      paginate_batches

      @batch_with_health_dec = @group_remit.batches_without_health_dec
      @batch_with_incorrect_prem = @group_remit.batches_with_incorrect_prem
      @batch_without_rates = @group_remit.batches.where(premium: 0)
      @batch_for_correction = @group_remit.batches_for_correction
    end


    def new
      name = "#{@agreement.plan.acronym.upcase}-#{Date.today.strftime('%m%d%y')}"
      # @group_remit = @agreement.group_remits.new(type: "LoanInsurance::GroupRemit", name: "#{Date.today.day}#{Date.today.strftime("%B").upcase}#{Date.today.year}")
      @group_remit = @agreement.group_remits.new(type: "LoanInsurance::GroupRemit", name: name)
      @p = params[:p]
    end

    def create
      if params[:pid].present?
        @agreement = Agreement.find(params[:agreement_id])
        official_receipt = Treasury::CashierEntry.find_by(id: params[:pid])
        existing_gr = official_receipt.group_remit

        if existing_gr.present?
          encoder = User.find(existing_gr.mis_user).get_fullname

          return redirect_to mis_view_ors_path(t: 'ne'), alert: "OR already encoded by #{encoder}"
        end
      end

      @group_remit = @agreement.group_remits.new
      @group_remit.creator_id = current_user.id
      @reference_receipt = ReferenceReceipt.new


      if official_receipt.present?
        @group_remit.official_receipt = official_receipt.or_no
        @group_remit.cashier_entries = official_receipt
      end

      @group_remit.type = "LoanInsurance::GroupRemit"
      if current_user.is_mis?
        return redirect_to loan_insurance_group_remits_path, alert: "Please choose if process is Old or New" if params[:is_old_process].nil?
        @group_remit.is_old_process = false if params[:is_old_process] == "false"
        @group_remit.mis_entry = true
        @group_remit.mis_user = current_user.id
        @group_remit.coop_branch = @cooperative.coop_branches.find_by(id: params[:coop_branch_id])
        @reference_receipt = nil
        @group_remit.reference_receipt_id = nil

      elsif current_user.is_agent?
        @group_remit.coop_branch = @cooperative.coop_branches.find_by(id: params[:coop_branch_id])
        @group_remit.is_old_process = false
        @reference_receipt.ref_no = params[:ref_no]
        @reference_receipt.amount = params[:ref_amount]
        @reference_receipt.ref_date = params[:ref_date]
        @reference_receipt.group_remit = @group_remit # Associate the ReferenceReceipt with the GroupRemit
        @reference_receipt.created_by = current_user.userable.user

      else
        @group_remit.coop_branch = current_user.userable.coop_branch
        @group_remit.is_old_process = false
        @reference_receipt = nil  # Skip ReferenceReceipt creation for non-agent users
        @group_remit.reference_receipt_id = nil
      end

      begin
        @reference_receipt.save! if @reference_receipt.present?


        if @group_remit.save!
          gr_count = @agreement.group_remits.loan_remits.where("created_at >= ?", Date.today.beginning_of_month).count
          @group_remit.name = "#{@agreement.plan.acronym.upcase}-#{@group_remit.id}-#{Date.today.strftime('%-m%y')}-#{gr_count+1}"
          @group_remit.reference_receipt_id = @reference_receipt.id if @reference_receipt.present?

          @group_remit.save!




          Treasury::CashierEntry.find_by(or_no: @group_remit.official_receipt).update!(group_remit: @group_remit) if @group_remit.official_receipt.present?
          if @group_remit.agreement.plan.acronym == "LPPI"
            redirect_to loan_insurance_group_remit_path(@group_remit), notice: "New batch created"
          else
            redirect_to sii_index_loan_insurance_group_remits_path(p: "sii"), notice: "New batch created"
          end
        else
          render :new
        end
      rescue ActiveRecord::RecordInvalid => e
        redirect_to loan_insurance_group_remits_path, alert: e.message.gsub(/^Validation failed: /, "")
      end
    end

    def new_deposit
      @group_remit = LoanInsurance::GroupRemit.find(params[:id])
      @deposit = Deposit.new(reference_receipt_id: @group_remit.reference_receipt.id)

      @deposits = @group_remit.reference_receipt.deposits
    end
def create_deposit
  # Ensure the correct group_remit is found using the ID
  @group_remit = LoanInsurance::GroupRemit.find(params[:id])

  # Find or create the ReferenceReceipt associated with the GroupRemit
  @reference_receipt = ReferenceReceipt.find_or_create_by(group_remit_id: @group_remit.id)

  # Create the deposit and associate it with the found ReferenceReceipt
  @deposit = Deposit.new(deposit_params)
  @deposit.reference_receipt = @reference_receipt

  if @deposit.save
    redirect_to loan_insurance_group_remit_path(@group_remit), notice: 'Deposit slip uploaded successfully.'
  else
    # Generate a string with bullet points
    error_message = @deposit.errors.full_messages.map { |msg| "• #{msg}" }.join("<br>").html_safe

    redirect_to loan_insurance_group_remit_path(@group_remit), alert: error_message
  end
end





    def show_deposits
      @group_remit = LoanInsurance::GroupRemit.find(params[:id])

      @deposits = @group_remit.reference_receipt.deposits
    end

    # Delete a specific deposit slip
    def destroy_deposit
      @deposit = Deposit.find(params[:deposit_id])
      @deposit.destroy
      redirect_to loan_insurance_group_remit_path(params[:id]), notice: 'Deposit slip deleted successfully.'
    end


    def edit_or
      @group_remit = LoanInsurance::GroupRemit.find(params[:id])
    end

    def revert_selected
      @batches = @group_remit.get_filtered_batches(params[:type])

      if @batches.update_all(insurance_status: :for_review)
        redirect_to @group_remit.process_coverage, notice: "Selected batches were successfully reverted back to For Review"
      end
    end

    def deny_selected
      @batches = @group_remit.get_filtered_batches(params[:type])

      if @batches.update_all(insurance_status: :denied)
        redirect_to @group_remit.process_coverage, notice: "Selected batches were successfully denied."
      end
    end

    def update
      @group_remit = LoanInsurance::GroupRemit.find(params[:id])

      if @group_remit.update(group_remit_params)
        redirect_to loan_insurance_group_remit_path(@group_remit), notice: "Official Receipt updated"
      else
        render :edit_or, status: :unprocessable_entity
      end
    end

    def destroy
      ctr = @group_remit.agreement.plan.acronym == "SII" ? 1 : 0
      if @group_remit.destroy!
        if ctr == 1
          redirect_to sii_index_loan_insurance_group_remits_path(p: "sii"), alert: "Remittance deleted"
        else
          redirect_to loan_insurance_group_remits_path, alert: "Remittance deleted"
        end
      end
    end

    def destroy_batches
      if @current_user.is_coop_user?
        batches = @group_remit.batches.where(creator_id: @current_user.id)
      else
        batches = @group_remit.batches
      end

      if batches.any?
        batches.destroy_all
        redirect_to loan_insurance_group_remit_path(@group_remit), alert: "Members cleared"
      else
        redirect_to loan_insurance_group_remit_path(@group_remit), alert: "No members to clear"
      end
    end


    private
    # create a secure params
    def group_remit_params
      params.require(:loan_insurance_group_remit).permit(:name, :type, :official_receipt, :or_date, :ref_no, :ref_amount, :ref_date)
    end

    def deposit_params
      params.require(:deposit).permit(:reference_receipt_id, :deposit_attachment)
    end

    def set_agreement
      case params[:p]
      when "sii"
        @agreement = @cooperative.agreements.sii.decorate
      else
        @agreement = @cooperative.agreements.lppi.decorate unless @cooperative.nil?
      end
    end

    def set_group_remit
      @group_remit = LoanInsurance::GroupRemit.find(params[:id]).decorate
    end
  end
