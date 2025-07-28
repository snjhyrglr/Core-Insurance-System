FactoryBot.define do
  # Department factory
  factory :department do
    sequence(:name) { |n| "Department #{n}" }
    sequence(:code) { |n| "DEPT#{n}" }
    status { :active }

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Branch factory
  factory :branch do
    sequence(:name) { |n| "Branch #{n}" }
    sequence(:code) { |n| "BR#{n}" }
    status { :active }

    association :territory

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Team factory
  factory :team do
    sequence(:name) { |n| "Team #{n}" }
    sequence(:code) { |n| "TEAM#{n}" }
    status { :active }

    association :branch

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Territory factory
  factory :territory do
    sequence(:name) { |n| "Territory #{n}" }
    sequence(:code) { |n| "TERR#{n}" }
    status { :active }

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Geo Region factory
  factory :geo_region do
    sequence(:name) { |n| "Region #{n}" }
    sequence(:code) { |n| "REG#{n}" }
    status { :active }

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Geo Province factory
  factory :geo_province do
    sequence(:name) { |n| "Province #{n}" }
    sequence(:code) { |n| "PROV#{n}" }
    status { :active }

    association :geo_region

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Geo Municipality factory
  factory :geo_municipality do
    sequence(:name) { |n| "Municipality #{n}" }
    sequence(:code) { |n| "MUN#{n}" }
    status { :active }

    association :geo_province

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Coop Branch factory
  factory :coop_branch do
    sequence(:name) { |n| "Coop Branch #{n}" }
    sequence(:code) { |n| "CB#{n}" }
    status { :active }

    association :cooperative
    association :geo_municipality

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Coop Member factory
  factory :coop_member do
    sequence(:first_name) { |n| "Member#{n}" }
    sequence(:last_name) { |n| "Doe#{n}" }
    sequence(:middle_name) { |n| "M#{n}" }
    sequence(:member_id) { |n| "MEM#{n.to_s.rjust(6, '0')}" }

    birth_date { Date.new(1990, 1, 1) }
    gender { 'M' }
    civil_status { 'Single' }
    nationality { 'Filipino' }

    contact_no { '09123456789' }
    email { 'member@example.com' }
    address { '123 Member Street' }

    status { :active }

    association :cooperative
    association :coop_branch
    association :member

    trait :male do
      gender { 'M' }
    end

    trait :female do
      gender { 'F' }
    end

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Member factory
  factory :member do
    sequence(:first_name) { |n| "Member#{n}" }
    sequence(:last_name) { |n| "Doe#{n}" }
    sequence(:middle_name) { |n| "M#{n}" }

    birth_date { Date.new(1990, 1, 1) }
    gender { 'M' }
    civil_status { 'Single' }
    nationality { 'Filipino' }

    contact_no { '09123456789' }
    email { 'member@example.com' }
    address { '123 Member Street' }

    coop_member { false }
    status { :active }

    trait :male do
      gender { 'M' }
    end

    trait :female do
      gender { 'F' }
    end

    trait :coop_member do
      coop_member { true }
    end

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Anniversary factory
  factory :anniversary do
    sequence(:name) { |n| "Anniversary #{n}" }
    anniversary_date { Date.current + 6.months }
    status { :active }

    association :agreement

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Agreement Benefit factory
  factory :agreement_benefit do
    sequence(:name) { |n| "Benefit #{n}" }
    description { 'Test benefit description' }
    insured_type { :principal }
    with_dependent { false }
    status { :active }

    association :agreement
    association :benefit

    trait :principal do
      insured_type { :principal }
    end

    trait :dependent do
      insured_type { :dependent }
    end

    trait :with_dependent do
      with_dependent { true }
    end

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Benefit factory
  factory :benefit do
    sequence(:name) { |n| "Benefit #{n}" }
    description { 'Test benefit description' }
    status { :active }

    association :plan

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Product Benefit factory
  factory :product_benefit do
    sequence(:name) { |n| "Product Benefit #{n}" }
    description { 'Test product benefit description' }
    coverage_amount { 100000.00 }
    main { false }
    status { :active }

    association :agreement_benefit

    trait :main do
      main { true }
    end

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Payment factory
  factory :payment do
    sequence(:payment_no) { |n| "PAY#{n.to_s.rjust(6, '0')}" }
    amount { 10000.00 }
    payment_date { Date.current }
    status { :pending }
    payment_type { :cash }

    association :payable, factory: :group_remit
    association :user

    trait :pending do
      status { :pending }
    end

    trait :approved do
      status { :approved }
    end

    trait :denied do
      status { :denied }
    end

    trait :cash do
      payment_type { :cash }
    end

    trait :check do
      payment_type { :check }
    end

    trait :bank_transfer do
      payment_type { :bank_transfer }
    end
  end

  # Treasury Cashier Entry factory
  factory :treasury_cashier_entry, class: 'Treasury::CashierEntry' do
    sequence(:or_no) { |n| "OR#{n.to_s.rjust(6, '0')}" }
    or_date { Date.current }
    amount { 10000.00 }
    status { :pending }

    association :entriable, factory: :group_remit
    association :user

    trait :pending do
      status { :pending }
    end

    trait :approved do
      status { :approved }
    end

    trait :denied do
      status { :denied }
    end
  end

  # Remark factory
  factory :remark do
    sequence(:remark) { |n| "Test remark #{n}" }
    status { :pending }

    association :remarkable, factory: :group_remit
    association :user

    trait :pending do
      status { :pending }
    end

    trait :approved do
      status { :approved }
    end

    trait :denied do
      status { :denied }
    end
  end

  # Batch Remark factory
  factory :batch_remark do
    sequence(:remark) { |n| "Test batch remark #{n}" }
    status { :pending }

    association :remarkable, factory: :batch
    association :user

    trait :pending do
      status { :pending }
    end

    trait :approved do
      status { :approved }
    end

    trait :denied do
      status { :denied }
    end
  end

  # Progress Tracker factory
  factory :progress_tracker do
    sequence(:description) { |n| "Progress tracker #{n}" }
    status { :pending }
    progress { 0 }

    association :trackable, factory: :group_remit

    trait :pending do
      status { :pending }
      progress { 0 }
    end

    trait :in_progress do
      status { :in_progress }
      progress { 50 }
    end

    trait :completed do
      status { :completed }
      progress { 100 }
    end
  end

  # Notification factory
  factory :notification do
    sequence(:title) { |n| "Notification #{n}" }
    sequence(:message) { |n| "Test notification message #{n}" }
    notification_type { :info }
    status { :unread }

    association :notifiable, factory: :group_remit

    trait :info do
      notification_type { :info }
    end

    trait :warning do
      notification_type { :warning }
    end

    trait :error do
      notification_type { :error }
    end

    trait :unread do
      status { :unread }
    end

    trait :read do
      status { :read }
    end
  end

  # Coverage Notification factory
  factory :coverage_notification do
    sequence(:title) { |n| "Coverage Notification #{n}" }
    sequence(:message) { |n| "Test coverage notification message #{n}" }
    notification_type { :info }
    status { :unread }

    association :coverageable, factory: :batch

    trait :info do
      notification_type { :info }
    end

    trait :warning do
      notification_type { :warning }
    end

    trait :error do
      notification_type { :error }
    end

    trait :unread do
      status { :unread }
    end

    trait :read do
      status { :read }
    end
  end

  # Transmittal OR factory
  factory :transmittal_or do
    sequence(:or_no) { |n| "TOR#{n.to_s.rjust(6, '0')}" }
    or_date { Date.current }
    amount { 10000.00 }
    status { :pending }

    association :transmittable, factory: :group_remit
    association :transmittal

    trait :pending do
      status { :pending }
    end

    trait :approved do
      status { :approved }
    end

    trait :denied do
      status { :denied }
    end
  end

  # Transmittal factory
  factory :transmittal do
    sequence(:transmittal_no) { |n| "TRANS#{n.to_s.rjust(6, '0')}" }
    transmittal_date { Date.current }
    status { :pending }

    association :user

    trait :pending do
      status { :pending }
    end

    trait :approved do
      status { :approved }
    end

    trait :denied do
      status { :denied }
    end
  end

  # Denied Member factory
  factory :denied_member do
    sequence(:reason) { |n| "Denial reason #{n}" }
    status { :denied }

    association :group_remit
    association :member

    trait :denied do
      status { :denied }
    end

    trait :reconsidered do
      status { :reconsidered }
    end
  end

  # User Level factory
  factory :user_level do
    active { true }

    association :user
    association :authority_level

    trait :active do
      active { true }
    end

    trait :inactive do
      active { false }
    end
  end

  # Authority Level factory
  factory :authority_level do
    sequence(:name) { |n| "Authority Level #{n}" }
    sequence(:code) { |n| "AUTH#{n}" }
    maxAmount { 100000.00 }
    entry_type { :underwriting }
    status { :active }

    trait :underwriting do
      entry_type { :underwriting }
    end

    trait :claim do
      entry_type { :claim }
    end

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end
  end

  # Report factory
  factory :report do
    sequence(:title) { |n| "Report #{n}" }
    sequence(:description) { |n| "Test report description #{n}" }
    report_type { :summary }
    status { :pending }

    association :user

    trait :summary do
      report_type { :summary }
    end

    trait :detailed do
      report_type { :detailed }
    end

    trait :pending do
      status { :pending }
    end

    trait :completed do
      status { :completed }
    end

    trait :failed do
      status { :failed }
    end
  end
end
