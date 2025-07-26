FactoryBot.define do
  factory :plan do
    sequence(:name) { |n| "Test Plan #{n}" }
    sequence(:acronym) { |n| "PLAN#{n.to_s.rjust(3, '0')}" }
    description { 'Test plan description' }
    status { :active }

    trait :lppi do
      name { 'Loan Protection Plan Insurance' }
      acronym { 'LPPI' }
    end

    trait :gyrt do
      name { 'Group Yearly Renewable Term' }
      acronym { 'GYRT' }
    end

    trait :gyrtbr do
      name { 'Group Yearly Renewable Term Basic Rate' }
      acronym { 'GYRTBR' }
    end

    trait :gyrtfr do
      name { 'Group Yearly Renewable Term Flat Rate' }
      acronym { 'GYRTFR' }
    end

    trait :sii do
      name { 'Standard Individual Insurance' }
      acronym { 'SII' }
    end

    trait :sip do
      name { 'Standard Individual Plan' }
      acronym { 'SIP' }
    end

    trait :inactive do
      status { :inactive }
    end

    trait :with_benefits do
      after(:create) do |plan|
        create_list(:benefit, 3, plan: plan)
      end
    end

    trait :with_rates do
      after(:create) do |plan|
        create_list(:gyrt_rate, 5, plan: plan)
      end
    end
  end
end
