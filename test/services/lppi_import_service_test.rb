require "test_helper"

class LppiImportServiceTest < ActiveSupport::TestCase
  def setup
    # Create minimal test data - using existing fixtures or creating simple objects
    @cooperative = Cooperative.first || Cooperative.create!(name: "Test Cooperative")
    @group_remit = GroupRemit.first || GroupRemit.create!(name: "Test Group Remit")
    @current_user = User.first || User.create!(email: "test@example.com", password: "Password123!")

    @service = LppiImportService.new(nil, @group_remit, @cooperative, @current_user)
  end

  test "parse_date should handle nil values" do
    assert_nil @service.send(:parse_date, nil)
    assert_nil @service.send(:parse_date, "")
    assert_nil @service.send(:parse_date, "   ")
  end

  test "parse_date should return Date objects for valid dates" do
    # Test ISO format (YYYY-MM-DD)
    assert_instance_of Date, @service.send(:parse_date, "2023-12-25")
    assert_equal Date.new(2023, 12, 25), @service.send(:parse_date, "2023-12-25")

    # Test MM/DD/YYYY format
    assert_instance_of Date, @service.send(:parse_date, "12/25/2023")
    assert_equal Date.new(2023, 12, 25), @service.send(:parse_date, "12/25/2023")

    # Test MM-DD-YYYY format
    assert_instance_of Date, @service.send(:parse_date, "12-25-2023")
    assert_equal Date.new(2023, 12, 25), @service.send(:parse_date, "12-25-2023")
  end

  test "parse_date should handle Date objects" do
    date = Date.new(2023, 12, 25)
    result = @service.send(:parse_date, date)
    assert_equal date, result
    assert_instance_of Date, result
  end

  test "parse_date should handle edge cases" do
    # Test with leading/trailing spaces
    assert_equal Date.new(2023, 12, 25), @service.send(:parse_date, "  2023-12-25  ")

    # Test with different separators
    assert_equal Date.new(2023, 12, 25), @service.send(:parse_date, "2023/12/25")
  end

  test "parse_date should return default date for invalid dates" do
    invalid_date = @service.send(:parse_date, "invalid-date")
    assert_instance_of Date, invalid_date
    assert_equal Date.parse("0001-01-01"), invalid_date
  end

  test "parse_date should handle DD/MM/YYYY format when day > 12" do
    # This should be interpreted as DD/MM/YYYY because day > 12
    assert_equal Date.new(2023, 12, 25), @service.send(:parse_date, "25/12/2023")

    # This should be interpreted as MM/DD/YYYY because day <= 12
    assert_equal Date.new(2023, 12, 5), @service.send(:parse_date, "12/05/2023")
  end
end
