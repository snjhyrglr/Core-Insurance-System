# frozen_string_literal: true

class Ability
  include CanCan::Ability

  def initialize(user)
    if user.is_mis?
      can :read, Agreement
      can :manage, Cooperative
      can :manage, Member
    end

    if user.is_claims?
      can :read, Agreement
      can :manage, Member
      can :manage, Claims::ClaimCoverage
    end

    if user.is_auditor?
      can :read, Agreement
    end

    if user.is_admin_marketing?
      can :manage, Agreement
      can :manage, Cooperative
    end

    if user.is_treasurer?
      can :manage, Treasury::BusinessCheck
    end

    if user.is_coop_user?
      can :manage, Cooperative
      can :manage, Member
    end

    can :manage, :all if user.admin?
  end
end
