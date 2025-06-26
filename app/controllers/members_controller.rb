class MembersController < InheritedResources::Base
  before_action :authenticate_user!
  before_action :set_member, only: %i[show edit update destroy show_coverages show_aggregate_loans]

  def import
    import_service = CsvImportService.new(
      :member,
      params[:file],
      @cooperative,
      nil,
      current_user
    )

    import_message = import_service.import

    if current_user.userable_type == 'CoopUser'
      import_redirect(coop_members_path, import_message)
    else
      import_redirect(@cooperative, import_message)
    end
  end

  def reindex
    Member.reindex!

    redirect_to search_members_path, notice: "Members reindex done."
  end

  def show_coverages
    @for_modal = params[:pro_cov].present? ? true : false
    @lppi_batches = LoanInsurance::Batch.get_member_lppi_coverages(@member).order(effectivity_date: :desc)
    @gyrt_batches = Batch.get_member_gyrt_coverages(@member).order(effectivity_date: :desc)
  end

  def show_aggregate_loans
    @title = "Aggregate Loans of #{@member}"

    @batches = @member.aggregate_loan
  end

  def search
    if params[:q]
      @q = params[:q]
      # results = Member.pagy_search(@q)
      results = Member.pagy_search(@q, sort: ['last_name:asc', 'first_name:asc'])
      @pagy, @members = pagy_meilisearch(results, limit: 10)
    else
      @pagy, @members = pagy Member.all.order(:last_name, :first_name), limit: 10
    end
    # @q = Member.ransack(params[:q])
    # @members = @q.result

    # if params[:q].present? && params[:q].values.any?(&:present?)
    #   @pagy, @members = pagy(@members, limit: 20, extra_link: 'data-turbo-frame="pagination"')
    # else
    #   @pagy, @members = pagy Member.all, limit: 20, extra_link: 'data-turbo-frame="pagination"'
    # end
  end

  def new
    # byebug
    # if params[:coop_id].present?
    #   @cooperative = Cooperative.find(params[:coop_id])
    # end
    if current_user.userable_type == "CoopUser"
      @cooperative = @my_coop
    else
      @cooperative = Cooperative.find(params[:c])
    end
    if params[:c_id].present?
      @cooperative = Cooperative.find(params[:c_id])
    end


    @group_remit = GroupRemit.find(params[:group_remit_id]) if params[:group_remit_id].present?
    denied_enrollee = DeniedEnrollee.find(params[:de]) if params[:de].present?
    @member = if params[:de].present?
                Member.new(last_name: denied_enrollee.last_name , first_name: denied_enrollee.first_name, middle_name: denied_enrollee.middle_name, birth_date: denied_enrollee.birthdate)
              else
                Member.new
              end

    @coop_member = @member.coop_members.build
    @coop_member.cooperative = @cooperative
    @prov = @muni = @brgy = []
    set_dummy_value if Rails.env.development?
    # raise "error"
  end

  def set_dummy_value
    if Rails.env.development?
      # @member.birth_place = FFaker::Address.city
      # @member.address = FFaker::Address.street_address
      @member.last_name = FFaker::Name.last_name
      @member.first_name = FFaker::Name.first_name
      @member.middle_name = FFaker::Name.last_name
      @member.birth_date = FFaker::Time.date
    end
  end

  def create
    # @cooperative = @my_coop if current_user.userable_type == "CoopUser"
    @group_remit = GroupRemit.find(params[:member][:group_remit]) if params[:member][:group_remit].present?
    @cooperative = Cooperative.find(member_params[:coop_members_attributes]["0"][:cooperative_id])

    begin
      @member = Member.find_or_initialize_by(
                      first_name: member_params[:first_name].squish,
                      last_name: member_params[:last_name].squish,
                      birth_date: member_params[:birth_date]
                      )
    rescue ActiveRecord::StatementInvalid
      return render :new, status: :unprocessable_entity
    end

    @member.middle_name = member_params[:middle_name].squish
    coop_member_params = enriched_coop_member_params
    coop_member = @cooperative.coop_members.find_or_initialize_by(
      member_id: @member&.id,
      coop_branch_id: member_params[:coop_members_attributes]["0"][:coop_branch_id]
    )

    respond_to do |format|
      if coop_member.new_record?
        @member.assign_attributes(member_params.except(:denied_enrollee_id).merge(coop_members_attributes: { "0" => coop_member_params }))

        if @member.save
          if member_params[:denied_enrollee_id].present?
            denied_enrollee = DeniedEnrollee.find(member_params[:denied_enrollee_id])
            denied_enrollee.destroy
            format.html { redirect_to denied_enrollees_path, notice: "#{'Member added'}" }
          else
            format.html {
              if (current_user.userable_type == 'CoopUser')
                # coop_member = @member.coop_members.find_by(cooperative_id: @cooperative.id)
                redirect_to coop_members_path(cooperative_id: @cooperative.id),
                notice: "#{'Member added'}"
              elsif (current_user.userable_type == 'Employee' || current_user.userable_type = 'Agent')
                if @group_remit.present?
                  redirect_to @group_remit, notice: "#{'Member added'}"
                else
                  redirect_to cooperative_path(@cooperative), notice: "#{'Member added'}"
                end
              end
            }
          end
        else
          format.html { render :new, status: :unprocessable_entity }
        end
      elsif coop_member.persisted?
        format.html {
          if current_user.userable_type == 'CoopUser'
            redirect_to coop_members_path(cooperative_id: @my_coop.id),
            alert: "#{'Member already enrolled.'}"
          elsif current_user.userable_type == 'Employee'
            redirect_to cooperative_path(@cooperative), alert: "#{'Member already enrolled.'}"
          end
        }
      end
    end
  end

  def edit
    @member = Member.find(params[:id])

    if params[:cooperative_id]
      @cooperative = Cooperative.find(params[:cooperative_id])
    end

    @prov = GeoProvince.where(geo_region_id: @member.geo_region_id)
    @muni = GeoMunicipality.where(geo_province_id: @member.geo_province_id)
    @brgy = GeoBarangay.where(geo_municipality_id: @member.geo_municipality_id)

    @coop_member = @member.coop_members.find_by(cooperative_id: @cooperative.id)
  end

  def update
    @cooperative = Cooperative.find(params[:member][:coop_member][:cooperative_id])
    @member = Member.find(params[:id])
    @coop_member = @member.coop_members.find_by(cooperative_id: @cooperative)
    @coop_member.coop_branch_id = params[:member][:coop_member][:coop_branch_id]
    @coop_member.save!

    respond_to do |format|
      if @member.update(member_params.except(:denied_enrollee_id))
        @coop_member.updated_by = current_user.id
        @coop_member.updator_type = current_user.userable_type
        @coop_member.import_type = :manual
        @coop_member.save!

        format.html {
          if current_user.is_coop_user?
            redirect_to coop_members_path,
            notice: 'Member was successfully updated.'
          elsif current_user.is_employee?
            redirect_to cooperative_path(@cooperative), notice: 'Member was successfully updated.'
          end
        }
      else
        format.html { render :new, status: :unprocessable_entity }
      end
    end
  end

  def destroy
    @member.destroy

    respond_to do |format|
      redirect_to cooperative_path(@cooperative), notice: 'Member was successfully updated.'
    end
  end

  private

  def set_member
    @member = Member.find(params[:id])
  end
  def member_params
    params.require(:member).permit(:denied_enrollee_id, :birth_place, :address, :sss_no, :tin_no, :civil_status, :legal_spouse, :height, :weight, :occupation, :employer, :work_address, :work_phone_number, :last_name, :first_name, :middle_name, :suffix, :email, :mobile_number, :birth_date, :gender, :geo_region_id, :geo_province_id, :geo_municipality_id, :geo_barangay_id,
      coop_members_attributes: [:id, :cooperative_id, :coop_branch_id, :membership_date, :created_by, :creator_type, :import_type, :transferred, :_destroy])
  end

  def enriched_coop_member_params
    member_params[:coop_members_attributes]["0"].merge(
      created_by: current_user.id,
      creator_type: current_user.userable_type,
      import_type: :manual
    )
  end

  def import_redirect(path, import_message)
    if import_message.is_a?(String)
      redirect_to path, alert: import_message
    else
      redirect_to path,
notice: "#{import_message[:created_members_counter] > 0 ? "#{import_message[:created_members_counter]} members enrolled. " : '' } #{import_message[:updated_members_counter] > 0 ? "#{import_message[:updated_members_counter]} members updated." : ''} #{import_message[:denied_enrollees_counter] > 0 ? "#{import_message[:denied_enrollees_counter]} members denied." : ''}"
    end
  end
end
