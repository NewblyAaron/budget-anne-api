require 'rails_helper'

RSpec.describe Auth::RequestPasswordReset, type: :interactor do
  let(:user) { create(:user) }

  describe '.call' do
    context 'when email exists' do
      it 'succeeds, sets user and token, and sends email' do
        expect {
          context = Auth::RequestPasswordReset.call(email: user.email)
          expect(context).to be_a_success
          expect(context.user).to eq(user)
          expect(context.reset_token).to be_present
        }.to have_enqueued_mail(AuthMailer, :password_reset)
      end
    end

    context 'when email does not exist' do
      it 'succeeds but does not set user or send email' do
        expect {
          context = Auth::RequestPasswordReset.call(email: 'notfound@example.com')
          expect(context).to be_a_success
          expect(context.user).to be_nil
          expect(context.reset_token).to be_nil
        }.not_to have_enqueued_mail(AuthMailer, :password_reset)
      end
    end
  end
end
