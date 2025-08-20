class AgentsController < ApplicationController
  before_action :set_agent, only: %i[ show edit update destroy sales_invoices collection_receipts ]
  before_action :authenticate_user!, only: %i[ index show edit update destroy ]
  skip_before_action :authenticate_user!, only: [:show]


  # GET /agents or /agents.json
  def index
    if current_user.life_ops_head? || current_user.senior_officer?
      @agents = Agent.territory_agents(current_user).order(:last_name) 

      @group_remits_mis = GroupRemit.agent_mis_encoded(@agents)
    else
      @agents = Agent.where().order(:last_name)
    end
  end

  # GET /agents/1 or /agents/1.json
  def show
    @cashier_entries = @agent.cashier_entries.order(or_date: :desc)
    @calendar, @pagy, @invoices = pagy_calendar(@cashier_entries, month: {order: :desc})

    # Filter and sum for the current month
    @current_month_approved = @cashier_entries.posted
                                              .within_or_date(@calendar[:month].from, @calendar[:month].to)
                                              .sum(:agent_com)
    @current_month_pending = @cashier_entries.pending
                                             .within_or_date(@calendar[:month].from, @calendar[:month].to)
                                             .sum(:agent_com)


     @agent = Agent.find(params[:id])
    # render json: @agent
  end

  def sales_invoices
    @invoices = Treasury::CashierEntry.by_agent(@agent.id, 0)
  end

  def collection_receipts
    @receipts = PaymentReceipt.by_agent(Treasury::CashierEntry.by_agent(@agent.id, 0))
  end

  def agent_reg_details
    agent = Agent.find(params[:id])
    render json: agent
  end

  # GET /agents/new
  def new
    if Rails.env.development?
      @agent = Agent.new(last_name: FFaker::Name.last_name, first_name: FFaker::Name.first_name, middle_name: FFaker::Name.last_name, mobile_number: FFaker::PhoneNumber)
    else
      @agent = Agent.new
    end

    # new instance of the "User" class associated with the "Agent" instance.
    @agent.build_user
  end

  # GET /agents/1/edit
  def edit
  end

  # POST /agents or /agents.json
  def create
    @form = :agent
    @agent = Agent.new(agent_params)

    # initialize other forms
    @coop_user = CoopUser.new()
    @coop_user.build_user

    # new employee
    @employee = Employee.new()
    @employee.build_user

    first_name = params[:agent][:first_name].strip.downcase
    last_name = params[:agent][:last_name].strip.downcase

    # Find the existing agent by first_name and last_name (case-insensitive)
    existing_agent = Agent.where('LOWER(first_name) = ? AND LOWER(last_name) = ?', first_name, last_name).first
    @available_agents = Agent.order(:last_name)

    respond_to do |format|
      if existing_agent
        @agent = existing_agent
        @user = @agent.user # Check if agent already has an associated user

        if @user.nil?
          # If the agent has no associated user, create one
          @user = User.new(user_params)
          @user.userable = @agent # Associate user with the agent

          if @user.save
            flash[:notice] = "Agent email updated successfully. Wait for the admin to approve your account."
            format.html { redirect_to authenticated_root_path }
          else
            flash[:alert] = "There was an error updating the agent email."
            format.html { render 'devise/registrations/new', status: :unprocessable_entity }
          end
        else
          flash[:alert] = "Agent already exists with an email."
          format.html { redirect_to authenticated_root_path }
        end
      else
        # If agent does not exist, create a new agent and associate with a user
        @user = User.new(user_params)
        @user.userable = @agent

        if @agent.save
          puts "\n\n\n\n\n"
          puts "User Successfully Saved"
          puts @user.errors.full_messages
          puts @agent.errors.full_messages
          puts "\n\n\n\n\n"
          flash[:notice] = "Agent created successfully."
          format.html { redirect_to agents_path }
        else
          puts "\n\n\n\n\n"
          puts "User errors: #{@user.errors.full_messages}"
          puts "Agent errors: #{@agent.errors.full_messages}"
          puts "\n\n\n\n\n"
          flash[:alert] = "There was an error creating the agent."
          format.html { render 'devise/registrations/new', status: :unprocessable_entity }
        end
      end
    end
  end

  # PATCH/PUT /agents/1 or /agents/1.json
  def update
    respond_to do |format|
      if @agent.update(agent_params)
        format.html { redirect_to agent_url(@agent), notice: "Agent was successfully updated." }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.turbo_stream { render :form_update, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /agents/1 or /agents/1.json
  def destroy
    @agent.destroy

    respond_to do |format|
      format.html { redirect_to agents_url, notice: "Agent was successfully destroyed." }
    end
  end

  private
  # Use callbacks to share common setup or constraints between actions.
  def set_agent
    @agent = Agent.find(params[:id])
  end

  # Only allow a list of trusted parameters through.
  def agent_params
    params.require(:agent)
          .permit(:csa_id, :last_name, :first_name, :middle_name, :birthdate, :mobile_number, :agent_group_id, :full_name,
                  user_attributes: [:email, :password, :password_confirmation, :userable_type, :userable_id])
  end

  def user_params
    params.require(:agent).require(:user_attributes).permit(:email, :password, :password_confirmation)
  end

  def pagy_calendar_filter(collection, from, to)
    collection.where(or_date: from...to)
  end

  def pagy_calendar_period(collection)
    starting = collection.minimum(:or_date) || Date.current.beginning_of_month
    ending   = collection.maximum(:or_date) || Date.current.end_of_month

    [starting.in_time_zone, ending.in_time_zone]
  end

end
