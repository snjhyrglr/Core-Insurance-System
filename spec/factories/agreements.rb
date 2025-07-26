FactoryBot.define do
  factory :agreement do
    sequence(:moa_no) { |n| "MOA#{n.to_s.rjust(6, '0')}" }
    sequence(:moa_name) { |n| "Test MOA #{n}" }
    sequence(:description) { |n| "Test agreement description #{n}" }

    entry_age_from { 18 }
    entry_age_to { 65 }
    exit_age { 70 }
    contestability { 2 }
    nel { 1 }
    nml { 1 }
    anniversary_type { 'Single' }
    coop_sf { 10.0 }
    agent_sf { 5.0 }
    minimum_participation { 100 }

    association :cooperative
    association :plan
    association :agent
    association :team
    association :creator, factory: :user
    association :editor, factory: :user

    trait :lppi do
      association :plan, factory: [:plan, :lppi]
    end

    trait :gyrt do
      association :plan, factory: [:plan, :gyrt]
    end

    trait :gyrtbr do
      association :plan, factory: [:plan, :gyrtbr]
    end

    trait :gyrtfr do
      association :plan, factory: [:plan, :gyrtfr]
    end

    trait :sii do
      association :plan, factory: [:plan, :sii]
    end

    trait :sip do
      association :plan, factory: [:plan, :sip]
    end

    trait :monthly_anniversary do
      anniversary_type { '12 months' }
    end

    trait :multiple_anniversary do
      anniversary_type { 'Multiple' }
    end

    trait :with_benefits do
      after(:create) do |agreement|
        create_list(:agreement_benefit, 3, agreement: agreement)
      end
    end

    trait :with_loan_rates do
      after(:create) do |agreement|
        create_list(:loan_insurance_rate, 5, agreement: agreement)
      end
    end

    trait :with_special_arrangements do
      after(:create) do |agreement|
        create_list(:special_arrangement, 2, agreement: agreement)
      end
    end

    trait :with_emp_agreements do
      after(:create) do |agreement|
        create_list(:emp_agreement, 3, agreement: agreement)
      end
    end

    trait :with_anniversaries do
      after(:create) do |agreement|
        create_list(:anniversary, 2, agreement: agreement)
      end
    end

    trait :complete do
      with_benefits
      with_loan_rates
      with_special_arrangements
      with_emp_agreements
      with_anniversaries
    end
  end
end
