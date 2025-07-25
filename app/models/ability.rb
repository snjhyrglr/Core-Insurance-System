# frozen_string_literal: true

class Ability
  include CanCan::Ability

  def initialize(user)

    if user.is_branch_head?
      can :manage, ProcessCoverage
      can [:read, :show_details], Agreement
      cannot :manage, User
      can :manage, ProcessRemark
      can :lppi_summary, GroupRemit
      can :manage, Transmittal
      can :read, Cooperative
      can :read, Member

      claims_access
    end

    if user.is_coso?
      can :read, Agreement
      can :read, Cooperative
      claims_access
    end

    if user.is_mis?
      can :read, Agreement
      can :manage, Cooperative
      can :manage, Member
      can :or_report, :dashboard
    end

    if (user.userable == "Employee" && user.userable.department_id == 22) || user.branch_head?
      can :read, Agreement
      can :manage, Cooperative
      can :manage, Member
      can :or_report, :dashboard

      claims_access
    end

    if user.is_claims? || user.is_csa?
      can :read, Agreement
      can :manage, Member
      claims_access
    end

    if user.is_auditor?
      can :read, Agreement
      claims_access
    end

    if user.is_admin_marketing?
      can :manage, Agreement
      can :manage, Cooperative
      can :manage, Target
    end

    if user.is_treasurer?
      can :manage, Treasury::BusinessCheck
      can :manage, Treasury::CashierEntry
      can :manage, PaymentReceipt
    end

    if user.is_coop_user?
      can :manage, Cooperative
      can :manage, Member
      can :manage, GroupRemit
      can :read, Claims::ClaimRemark
      can :read, Claims::ProcessClaim
      can :manage, Claims::ProcessClaim
    end

    if user.is_agent?
      can :read, Agreement
      can :manage, GroupRemit
      can :manage, Cooperative
      can :manage, Member
      can :read, Claims::ClaimRemark
      can :read, Claims::ProcessClaim
      can :manage, Claims::ProcessClaim
      can :manage, Target

    end

    if user.is_und?
      can :manage, ProcessCoverage
      can [:read, :show_details], Agreement
      cannot :manage, User
      can :manage, ProcessRemark
      can :lppi_summary, GroupRemit
      can :manage, Transmittal
    end

    if user.is_accountant?
      claims_access
    end

    can :manage, :all if user.admin?
  end

  def claims_access
    can :manage, claims_models
  end

  def view_claims
    can :read, claims_models
  end

  def claims_models
    [
      Claims::ClaimCoverage,
      Claims::ProcessClaim,
      Claims::Cause,
      Claims::CfAccount,
      Claims::CfAvailment,
      Claims::CfLedger,
      Claims::CfReplenish,
      Claims::ClaimApprover,
      Claims::ClaimAttachment,
      Claims::ClaimBenefit,
      Claims::ClaimCause,
      Claims::ClaimConfinement,
      Claims::ClaimCoverageReinsurance,
      Claims::ClaimCoverage,
      Claims::ClaimDistribution,
      Claims::ClaimDocumentRequest,
      Claims::ClaimDocument,
      Claims::ClaimPayment,
      Claims::ClaimReinsurance,
      Claims::ClaimRemark,
      Claims::ClaimRequestForPayment,
      Claims::ClaimRetrieval,
      Claims::ClaimTypeBenefit,
      Claims::ClaimTypeDocument,
      Claims::ClaimTypeNature,
      Claims::ClaimType
    ]
  end
end
