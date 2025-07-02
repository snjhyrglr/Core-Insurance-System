class ApplicationController < ActionController::Base
  include Pagy::Backend

  add_flash_types :warning
  before_action :set_cooperative, :set_authority_level, :set_current_date, :set_retention_limit, :authenticate_user!,
                :set_agreement_team, :set_branch
  before_action :clear_stored_location, only: [:new]



  # authorize_resource unless: :devise_controller?

  # rescue_from CanCan::AccessDenied do |exception|
  #   respond_to do |format|
  #     format.json { head :forbidden }
  #     format.html { redirect_back(fallback_location: current_user, alert: "Sorry, you are not authorized to access that action or page.") }
  #   end
  # end

  def root
    if current_user.admin?
      redirect_to admin_dashboards_path
      # redirect_to admin_dashboard_user_index_path
    else
      case current_user.userable_type
      when 'Agent' then redirect_to agent_dashboards_path
      when 'CoopUser' then redirect_to coop_dashboards_path
      when 'Employee'
        if current_user.medical_director?
          redirect_to med_directors_home_path
        elsif current_user.branch_head?
          redirect_to branch_head_dashboards_path
        else
          case current_user.userable.department_id
            # when 26 then redirect_to treasury_dashboard_path
          when 11 then redirect_to accounting_dashboards_path
          when 13 then redirect_to coso_dashboards_path
          when 15 then redirect_to mis_dashboards_path
          when 16 then redirect_to branch_head_dashboards_path
          when 14 then redirect_to actuarial_dashboards_path
          when 17, 29 then redirect_to process_coverages_path
            # when 19 then redirect_to claims_dashboard_claims_process_claims_path
          when 19 then redirect_to claims_dashboards_path
          when 22 then redirect_to csa_dashboards_path
          when 26 then redirect_to treasury_dashboards_path
          # when 27 then redirect_to audit_dashboard_path
          when 27 then redirect_to audit_for_audits_path
          when 28 then redirect_to admin_marketing_dashboards_path
          when 32 then redirect_to sales_marketing_dashboards_path
          else redirect_to employees_path
          end
        end
      else
        super
      end
    end
  end

  private

  def set_cooperative
    if current_user
      if current_user.userable_type == 'CoopUser'
        session[:c_id] ||= current_user.userable.cooperative_id
        @cooperative ||= Cooperative.find_by(id: session[:c_id])
        @my_coop = @cooperative
      elsif params[:c_id]
        session[:c_id] = params[:c_id]
        @cooperative = Cooperative.find_by(id: session[:c_id])
      else
        @cooperative = Cooperative.find_by(id: session[:c_id])
      end
    end
  end

  def set_branch
    if current_user
      if current_user.userable_type == "Employee"
        @my_branch = current_user.userable.branch
      end
    end
  end

  def set_authority_level
    user_levels = current_user.user_levels.where(active: 1) if current_user
    if current_user.nil? || user_levels.empty?
      session[:max_amount] = 0
      session[:claims_max_amount]
    else
      user_levels.each do |ul|

        if ul.authority_level.claim?
          session[:claims_max_amount] = ul.authority_level.maxAmount
          @claims_user_authority_level = ul.authority_level
          @claims_user_levels = user_levels
        elsif ul.authority_level.reconsider?
          session[:reconsider_limit] = ul.authority_level.maxAmount
          @claims_user_reconsider = ul.authority_level
        elsif ul.authority_level.underwriting?
          session[:max_amount] = ul.authority_level.maxAmount
        end
      end
      # raise "error"
    end
  end

  def set_agreement_team
    # @agreement = Agreement.join
    # @agreements = Agreement.joins(emp_agreement: { team: :team_users })
    #                   .where(employee_team: { employee_id: current_user.id })
  end

  def set_current_date
    @current_date = Time.now
  end

  def set_retention_limit
    @retention_limit = LoanInsurance::Retention.find_by(active: true).amount if current_user
  end

  def check_agent
    unless current_user.userable_type == 'Agent' || current_user.userable_type == 'Employee'
      render file: "#{Rails.root}/public/404.html", status: :not_found
    end
  end

  def check_emp_department
    unless (current_user.userable_type == 'Employee' && (current_user.userable.department_id == 17 || current_user.userable.department_id == 28 || current_user.userable.department_id == 29 || current_user.userable.department_id == 32)) || current_user.senior_officer? || current_user.admin? || current_user.is_branch_head? # check if underwriting
      render file: "#{Rails.root}/public/404.html", status: :not_found
    end
  end

  def check_actuarial_reinsurance
    unless (current_user.userable_type == 'Employee' && current_user.userable.department_id == 14) || current_user.senior_officer? # check if underwriting
      render file: "#{Rails.root}/public/404.html", status: :not_found
    end
  end

  def check_employee
    unless current_user.userable_type == 'Employee'
      render file: "#{Rails.root}/public/404.html", status: :not_found
    end
  end

  def check_admin
    unless current_user.admin?
      render file: "#{Rails.root}/public/404.html", status: :not_found
    end
  end

  def initialize_or_select
    session[:or_selected] ||= []
  end
  # def set_retention_limit
  #   @retention_limit = Retention.find_by(active: true)
  # end

  private

  def clear_stored_location
    session.delete(:user_return_to)
  end

  protected
  # Overwriting the sign_out redirect path method for unapproved users
  def after_sign_in_path_for(resource)
    if resource.is_a?(User) && !resource.approved?
      sign_out resource
      root_path
  # Temporary fix when agent logs in to ensure correct redirection.
    elsif resource.userable_type == "Agent"
      agent_dashboards_path
    else

      super
    end
  end

end
