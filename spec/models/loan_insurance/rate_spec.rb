RSpec.describe LoanInsurance::Rate, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:min_age) }
    it { should validate_presence_of(:max_age) }
    it { should validate_presence_of(:min_amount) }
    it { should validate_presence_of(:max_amount) }
    it { should validate_presence_of(:annual_rate) }
    it { should validate_presence_of(:coop_sf) }
    it { should validate_presence_of(:agent_sf) }
    it { should validate_presence_of(:nel) }
    it { should validate_presence_of(:nml) }
    it { should validate_presence_of(:contestability) }
  end

  describe 'associations' do
    it { should belong_to(:agreement) }
    it { should have_many(:riders) }
  end
end
