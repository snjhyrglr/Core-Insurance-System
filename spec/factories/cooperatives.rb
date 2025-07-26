FactoryBot.define do
  factory :cooperative do
    sequence(:name) { |n| "Test Cooperative #{n}" }
    sequence(:acronym) { |n| "COOP#{n.to_s.rjust(3, '0')}" }
    address { '123 Test Street' }
    contact_no { '09123456789' }
    email { 'test@coop.com' }
    status { :active }

    association :geo_region
    association :geo_province
    association :geo_municipality

    trait :inactive do
      status { :inactive }
    end

    trait :suspended do
      status { :suspended }
    end

    trait :with_branches do
      after(:create) do |cooperative|
        create_list(:coop_branch, 3, cooperative: cooperative)
      end
    end

    trait :with_members do
      after(:create) do |cooperative|
        create_list(:coop_member, 5, cooperative: cooperative)
      end
    end

    trait :with_agreements do
      after(:create) do |cooperative|
        create_list(:agreement, 2, cooperative: cooperative)
      end
    end

    trait :with_banks do
      after(:create) do |cooperative|
        create_list(:coop_bank, 2, cooperative: cooperative)
      end
    end

    trait :complete do
      with_branches
      with_members
      with_agreements
      with_banks
    end
  end
end
