FactoryBot.define do
  factory :coop_user do
    sequence(:first_name) { |n| "CoopUser#{n}" }
    sequence(:last_name) { |n| "Doe#{n}" }
    sequence(:middle_name) { |n| "M#{n}" }

    birth_date { Date.new(1990, 1, 1) }
    gender { 'M' }
    civil_status { 'Single' }
    nationality { 'Filipino' }

    contact_no { '09123456789' }
    email { 'coopuser@example.com' }
    address { '123 Coop Street' }

    status { :active }

    association :cooperative
    association :coop_branch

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

    trait :suspended do
      status { :suspended }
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

    trait :with_coop_members do
      after(:create) do |coop_user|
        create_list(:coop_member, 3, coop_user: coop_user)
      end
    end

    trait :complete do
      with_coop_members
    end
  end
end
