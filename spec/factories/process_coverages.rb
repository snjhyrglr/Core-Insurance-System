FactoryBot.define do
  factory :process_coverage do
    sequence(:description) { |n| "Test Process Coverage #{n}" }

    status { :for_process }
    process_date { nil }
    evaluate_date { nil }
    approve_date { nil }
    deny_date { nil }

    gross_premium { 100000.00 }
    coop_service_fee { 5000.00 }
    agent_commission { 5000.00 }
    net_premium { 90000.00 }

    member_count { 50 }
    approved_count { 45 }
    denied_count { 5 }

    association :group_remit
    association :processor, factory: :employee
    association :branch

    trait :for_process do
      status { :for_process }
    end

    trait :for_approval do
      status { :for_approval }
      evaluate_date { Date.current }
    end

    trait :approved do
      status { :approved }
      process_date { Date.current }
      approve_date { Date.current }
    end

    trait :denied do
      status { :denied }
      process_date { Date.current }
      deny_date { Date.current }
    end

    trait :for_reprocess do
      status { :for_reprocess }
    end

    trait :with_notifications do
      after(:create) do |process_coverage|
        create_list(:notification, 2, notifiable: process_coverage)
      end
    end

    trait :with_coverage_notifications do
      after(:create) do |process_coverage|
        create_list(:coverage_notification, 2, coverageable: process_coverage)
      end
    end

    trait :with_high_premium do
      gross_premium { 500000.00 }
      coop_service_fee { 25000.00 }
      agent_commission { 25000.00 }
      net_premium { 450000.00 }
    end

    trait :with_low_premium do
      gross_premium { 50000.00 }
      coop_service_fee { 2500.00 }
      agent_commission { 2500.00 }
      net_premium { 45000.00 }
    end

    trait :with_many_members do
      member_count { 200 }
      approved_count { 180 }
      denied_count { 20 }
    end

    trait :with_few_members do
      member_count { 10 }
      approved_count { 8 }
      denied_count { 2 }
    end

    trait :complete do
      with_notifications
      with_coverage_notifications
    end
  end
end
