class UserController < ApplicationController
	before_action :set_user, only: %i[ show edit update destroy set_role ]
    def index 
			# @users = User.all
			@q = User.ransack(params[:q])
			# @q = User.ransack(userable_of_Employee_type_last_name_or_userable_of_Employee_type_first_name)
			# raise 'errors'
			@users = @q.result(distinct: true)
	
			# use pagy
			@pagy, @users = pagy(@users, items: 10)
		end 

		def emp_users
			@q = User.where(userable_type: "Employee", rank: nil).ransack(params[:q])
			# @users = User.where(userable_type: "Employee", rank: nil)
			@users = @q.result(distinct: true).includes(userable: :department)

			@pagy_users, @filtered_users = pagy(@users, items: 10, link_extra: 'data-turbo-frame="p_users"')
		end

		def show
			@teams = @user.userable.teams
		end

		def set_role
		end

    def admin_dashboard
			@for_approved_users = User.where(approved: false)

			@pagy_users, @filtered_users = pagy(@for_approved_users, items: 10, link_extra: 'data-turbo-frame="pagination"')
    end

    def approved
			@user = User.find(params[:id])
			if @user.approved 
				@approve = 0
			else
				@approve = 1
			end
				
			#   @user.approved = @approve
			#   @registration.attend_date = DateTime.now
		
			respond_to do |format|
				if @user.update_attribute(:approved, @approve)
					format.html { redirect_back fallback_location: user_index_path }
				end
			end
		end

		def update
			if @user.update(user_params)
				redirect_to emp_users_user_index_path, notice: "User updated.", status: :see_other
			else
				render :edit, status: :unprocessable_entity
			end
		end

		def destroy
			# if @user.userable_type == "CoopUser"
			# 	@coop_user = Coop
			# end
			# @user.destroy
    	redirect_to user_url, notice: "User was successfully destroyed, Joke only.", status: :see_other
		end

		private

			def set_user 
				@user = User.find(params[:id])
			end

			def user_params
				params.require(:user).permit(:rank).tap do |user_params|
					user_params[:rank] = user_params[:rank].to_i
				end
			end
end
