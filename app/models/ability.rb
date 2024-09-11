# frozen_string_literal: true

class Ability
  include CanCan::Ability

  def initialize(user)
    if user.is_mis?
      can :read, Member
      can :read, Agreement
    end

    can :manage, Agreement if user.is_admin_marketing?
    can :manage, :all if user.admin?
  end
end
