# Contact form: emails the owner privately so no address is published on the site.
class ContactsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 5, within: 10.minutes, only: :create,
             with: -> { redirect_to new_contact_path, alert: "Too many messages. Try again in a few minutes." }

  TOPICS = [ "General question", "Trouble signing in", "Privacy or data request", "Report a problem" ].freeze

  def new
    @contact = default_contact
  end

  def create
    @contact = params.expect(contact: %i[name email topic message website]).to_h.symbolize_keys
    # Bots fill in the hidden "website" field; people never see it.
    return redirect_to(about_path, notice: "Message sent.") if @contact[:website].present?

    @errors = []
    @errors << "Please enter your email so we can reply." unless @contact[:email].to_s.match?(URI::MailTo::EMAIL_REGEXP)
    @errors << "Please write a message." if @contact[:message].to_s.strip.empty?
    @errors << "Message is too long." if @contact[:message].to_s.length > 5000
    @contact[:topic] = TOPICS.first unless TOPICS.include?(@contact[:topic])

    if @errors.empty?
      ContactMailer.message_received(**@contact.slice(:name, :email, :topic, :message)).deliver_later
      redirect_to about_path, notice: "Message sent. You'll get a reply by email."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def default_contact
    { name: Current.user&.name, email: Current.user&.email_address,
      topic: params[:topic].presence_in(TOPICS) || TOPICS.first, message: "" }
  end
end
