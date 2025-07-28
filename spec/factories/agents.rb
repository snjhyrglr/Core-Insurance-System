FactoryBot.define do
  factory :agent do
    sequence(:first_name) { |n| "Agent#{n}" }
    sequence(:last_name) { |n| "Doe#{n}" }
    sequence(:middle_name) { |n| "M#{n}" }
    sequence(:agent_code) { |n| "AGT#{n.to_s.rjust(6, '0')}" }

    birth_date { Date.new(1990, 1, 1) }
    gender { 'M' }
    civil_status { 'Single' }
    nationality { 'Filipino' }

    contact_no { '09123456789' }
    email { 'agent@example.com' }
    address { '123 Agent Street' }

    hire_date { Date.current - 1.year }
    status { :active }

    association :team
    association :branch

    trait :male do
      gender { 'M' }
    end

    trait :female do
      gender { 'F' }
    end

    trait :single do
      civil_status { 'Single' }
    end

    trait :married do
      civil_status { 'Married' }
    end

    trait :widowed do
      civil_status { 'Widowed' }
    end

    trait :divorced do
      civil_status { 'Divorced' }
    end

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end

    trait :terminated do
      status { :terminated }
    end

    trait :young do
      birth_date { Date.new(1995, 1, 1) }
    end

    trait :middle_aged do
      birth_date { Date.new(1985, 1, 1) }
    end

    trait :senior do
      birth_date { Date.new(1975, 1, 1) }
    end

    trait :with_agreements do
      after(:create) do |agent|
        create_list(:agreement, 3, agent: agent)
      end
    end

    trait :with_targets do
      after(:create) do |agent|
        create_list(:target, 2, agent: agent)
      end
    end

    trait :complete do
      with_agreements
      with_targets
    end
  end
end
