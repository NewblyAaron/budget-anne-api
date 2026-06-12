require "rails_helper"

RSpec.describe User, type: :model do
  subject do
    build(
      :user,
      display_name: "John Doe",
      email: "john.doe@gmail.com",
      password: "password123",
      password_confirmation: "password123"
    )
  end

  describe "validations" do
    it { should have_secure_password }
  end
end
