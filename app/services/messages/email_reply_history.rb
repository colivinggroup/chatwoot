class Messages::EmailReplyHistory
  def initialize(message, limit:, to:, cc:, bcc:)
    @message = message
    @conversation = message.conversation
    @address = @conversation.contact.email.to_s
    @limit = limit
    @single_recipient = recipient?(to) && Array(cc).compact_blank.empty? && Array(bcc).compact_blank.empty?
  end

  def messages
    return [@message] unless history_enabled?

    previous = @conversation.messages.chat.where(account_id: @message.account_id, message_type: %i[incoming outgoing])
                            .where(id: ...@message.id).where.not(status: :failed).where.not(source_id: [nil, ''])
                            .reorder(created_at: :desc, id: :desc).limit(@limit - 1).preload(sender: { avatar_attachment: :blob })

    # Stop at the first message whose audience cannot be verified.
    previous.take_while { |message| visible_to_recipient?(message) }.reverse << @message
  end

  private

  def history_enabled?
    @single_recipient && @message.outgoing? && !@message.forwarded? && @message.content_attributes['email_quote_appended'] != false
  end

  def visible_to_recipient?(message)
    attributes = message.content_attributes
    return recipient?(attributes.dig('email', 'from')) if message.incoming?

    !message.forwarded? && recipient?(attributes['to_emails']) &&
      Array(attributes['cc_emails']).compact_blank.empty? && Array(attributes['bcc_emails']).compact_blank.empty?
  end

  def recipient?(addresses)
    addresses = Array(addresses)
    @address.present? && addresses.one? && @address.casecmp?(addresses.first.to_s)
  end
end
