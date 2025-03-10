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

      can :manage, Claims::ClaimCoverage
      can :manage, Claims::ProcessClaim
      can :manage, Claims::Cause
      can :manage, Claims::CfAccount
      can :manage, Claims::CfAvailment
      can :manage, Claims::CfLedger
      can :manage, Claims::CfReplenish
      can :manage, Claims::ClaimApprover
      can :manage, Claims::ClaimAttachment
      can :manage, Claims::ClaimBenefit
      can :manage, Claims::ClaimCause
      can :manage, Claims::ClaimConfinement
      can :manage, Claims::ClaimCoverageReinsurance
      can :manage, Claims::ClaimCoverage
      can :manage, Claims::ClaimDistribution
      can :manage, Claims::ClaimDocumentRequest
      can :manage, Claims::ClaimDocument
      can :manage, Claims::ClaimPayment
      can :manage, Claims::ClaimReinsurance
      can :manage, Claims::ClaimRemark
      can :manage, Claims::ClaimRequestForPayment
      can :manage, Claims::ClaimRetrieval
      can :manage, Claims::ClaimTypeBenefit
      can :manage, Claims::ClaimTypeDocument
      can :manage, Claims::ClaimTypeNature
      can :manage, Claims::ClaimType
    end

    if user.is_coso?
      can :read, Agreement
    end

    if user.is_mis?
      can :read, Agreement
      can :manage, Cooperative
      can :manage, Member
      can :or_report, :dashboard
    end

    if user.userable == "Employee" && user.userable.department_id == 22
      can :read, Agreement
      can :manage, Cooperative
      can :manage, Member
      can :or_report, :dashboard

      can :manage, Claims::ClaimCoverage
      can :manage, Claims::ProcessClaim
      can :manage, Claims::Cause
      can :manage, Claims::CfAccount
      can :manage, Claims::CfAvailment
      can :manage, Claims::CfLedger
      can :manage, Claims::CfReplenish
      can :manage, Claims::ClaimApprover
      can :manage, Claims::ClaimAttachment
      can :manage, Claims::ClaimBenefit
      can :manage, Claims::ClaimCause
      can :manage, Claims::ClaimConfinement
      can :manage, Claims::ClaimCoverageReinsurance
      can :manage, Claims::ClaimCoverage
      can :manage, Claims::ClaimDistribution
      can :manage, Claims::ClaimDocumentRequest
      can :manage, Claims::ClaimDocument
      can :manage, Claims::ClaimPayment
      can :manage, Claims::ClaimReinsurance
      can :manage, Claims::ClaimRemark
      can :manage, Claims::ClaimRequestForPayment
      can :manage, Claims::ClaimRetrieval
      can :manage, Claims::ClaimTypeBenefit
      can :manage, Claims::ClaimTypeDocument
      can :manage, Claims::ClaimTypeNature
      can :manage, Claims::ClaimType
    end

    if user.is_claims?
      can :read, Agreement
      can :manage, Member
      can :manage, Claims::ClaimCoverage
      can :manage, Claims::ProcessClaim
      can :manage, Claims::Cause
      can :manage, Claims::CfAccount
      can :manage, Claims::CfAvailment
      can :manage, Claims::CfLedger
      can :manage, Claims::CfReplenish
      can :manage, Claims::ClaimApprover
      can :manage, Claims::ClaimAttachment
      can :manage, Claims::ClaimBenefit
      can :manage, Claims::ClaimCause
      can :manage, Claims::ClaimConfinement
      can :manage, Claims::ClaimCoverageReinsurance
      can :manage, Claims::ClaimCoverage
      can :manage, Claims::ClaimDistribution
      can :manage, Claims::ClaimDocumentRequest
      can :manage, Claims::ClaimDocument
      can :manage, Claims::ClaimPayment
      can :manage, Claims::ClaimReinsurance
      can :manage, Claims::ClaimRemark
      can :manage, Claims::ClaimRequestForPayment
      can :manage, Claims::ClaimRetrieval
      can :manage, Claims::ClaimTypeBenefit
      can :manage, Claims::ClaimTypeDocument
      can :manage, Claims::ClaimTypeNature
      can :manage, Claims::ClaimType
      can :manage, UserLevel
    end

    if user.is_auditor?
      can :read, Agreement
    end

    if user.is_admin_marketing?
      can :manage, Agreement
      can :manage, Cooperative
      can :manage, Target
    end

    if user.is_treasurer?
      can :manage, Treasury::BusinessCheck
    end

    if user.is_coop_user?
      can :manage, Cooperative
      can :manage, Member
      can :manage, GroupRemit
      can :read, Claims::ClaimRemark
      can :read, Claims::ProcessClaim
      can :manage, Claims::ProcessClaim
    end

    if user.is_und?
      can :manage, ProcessCoverage
      can [:read, :show_details], Agreement
      cannot :manage, User
      can :manage, ProcessRemark
      can :lppi_summary, GroupRemit
      can :manage, Transmittal
    end

    # if user.is_accountant?
    #   can :manage, Agent
    # end

    can :manage, :all if user.admin?
  end
end
