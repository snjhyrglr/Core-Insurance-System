module AgreementHelper
  def with_options?(agreement)
    # ['GYRTBR', 'GYRTFR', 'KOOPamilya', 'GBLISS', 'SIP', 'GYRT', 'YES'].include?(agreement.plan.acronym)
    ['GYRTBR', 'GYRTFR', 'GBLISS', 'GYRT'].include?(agreement.plan.acronym)
  end
end
