class EmployeesController < ApplicationController
  before_action :set_employee, only: %i[ show edit update destroy transfer_branch ]
  before_action :authenticate_user!, only: %i[ index show edit update destroy transfer_branch ]

  # GET /employees or /employees.json
  def index
    @q = Employee.ransack(params[:q])
    @employees = @q.result(distinct: true)
    # @f_employees = Employee.includes(:department).all
    @pagy, @employees = pagy(@employees, items: 20)
  end

  # GET /employees/1 or /employees/1.json
  def show
  end

  def transfer_branch
  end

  def ua_listings
    @employees = Employee.where(branch_id: current_user.userable.branch.territory.branches.pluck(:id), department_id: 17)
  end

  # GET /employees/new
  def new
    @employee = Employee.new
#     @employee = Employee.new(last_name: FFaker::Name.last_name, first_name: FFaker::Name.first_name, middle_name: FFaker::Name.last_name, employee_number: FFaker::Number,
# mobile_number: FFaker::PhoneNumber, designation: FFaker::String)

    # new instance of the "User" class associated with the "Employee" instance.
    # @employee.build_user
    # @employee = Employee.new(last_name: FFaker::Name.last_name, first_name: FFaker::Name.first_name, middle_name: FFaker::Name.last_name, mobile_number: FFaker::PhoneNumber.phone_calling_code, designation: FFaker::Job.job_noun)
  end

  # GET /employees/1/edit
  def edit
  end

  # POST /employees or /employees.json
  def create
    @form = :employee
    @employee = Employee.new(employee_params)
    # @employee = Employee.find_or_initialize_by(employee_number: params[:employee][:employee_number])

    # initialize other forms
    # new agent
    @agent = Agent.new()
    @agent.build_user

    # new coop_user
    @coop_user = CoopUser.new()
    @coop_user.build_user

    respond_to do |format|
      if @employee.save
        format.html { redirect_to unauthenticated_root_path, notice: "Account created successfully. Please wait for the admin to approve your account." }
      else
        @available_agents = Agent.order(:last_name)

        format.html { render 'devise/registrations/new', status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /employees/1 or /employees/1.json
  def update
    respond_to do |format|
      if @employee.update(employee_params)
        format.html { redirect_to request.referrer, notice: "Employee details updated!" }
        format.json { render :show, status: :ok, location: @employee }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @employee.errors, status: :unprocessable_entity }
        format.turbo_stream { render :form_update, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /employees/1 or /employees/1.json
  def destroy
    @employee.destroy

    respond_to do |format|
      format.html { redirect_to employees_url, notice: "Employee was successfully destroyed." }
    end
  end

  private
  # Use callbacks to share common setup or constraints between actions.
  def set_employee
    @employee = Employee.find(params[:id])
  end

  # Only allow a list of trusted parameters through.
  def employee_params
    params.require(:employee).permit(:last_name, :first_name, :middle_name, :birthdate, :employee_number, :mobile_number, :designation, :department_id, :branch_id,
    user_attributes: [:email, :password, :password_confirmation, :userable_type, :userable_id])
  end
end
