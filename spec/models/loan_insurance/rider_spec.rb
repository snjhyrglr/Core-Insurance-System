RSpec.describe LoanInsurance::Rider, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:rate_id) }
    it { should validate_presence_of(:benefit_id) }
    it { should validate_presence_of(:coverage_amount) }
  end

  describe 'associations' do
    it { should belong_to(:rate) }
    it { should belong_to(:benefit) }
  end
end
