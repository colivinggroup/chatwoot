class Email::SendOnEmailService < Base::SendOnChannelService
  private

  def channel_class
    Channel::Email
  end

  def perform_reply
    return unless message.email_notifiable_message?

    reply_mail = ConversationReplyMailer.with(account: message.account).email_reply(message).deliver_now
    Rails.logger.info("Email message #{message.id} sent with source_id: #{reply_mail.message_id}")
    record_delivery(reply_mail)
  rescue StandardError => e
    ChatwootExceptionTracker.new(e, account: message.account).capture_exception
    Messages::StatusUpdateService.new(message, 'failed', e.message).perform
  end

  def record_delivery(reply_mail)
    recipients = { 'to' => Array(reply_mail.to), 'cc' => Array(reply_mail.cc), 'bcc' => Array(reply_mail.bcc) }

    message.with_lock do
      attributes = message.content_attributes.merge('email_delivery_recipients' => recipients)
      message.update(source_id: reply_mail.message_id, content_attributes: attributes)
    end
  end
end
