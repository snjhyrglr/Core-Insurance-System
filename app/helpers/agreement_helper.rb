module AgreementHelper
  def with_options?(agreement)
    agreement.plan.acronym == 'GYRTBR' ||  agreement.plan.acronym == 'GYRTFR' || agreement.plan.acronym == "KOOPamilya" || agreement.plan.acronym == "GBLISS"
  end
end
