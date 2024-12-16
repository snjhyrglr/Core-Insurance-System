module UserHelper
  def employee_with_authority_level?(user)
    user.userable_type == "Employee" && !user.is_mis? && !user.is_accountant?
  end
end
