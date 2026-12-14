class Messages::EmailReplyHistory
  def initialize(message, limit:, to:, cc:, bcc:)
    @message = message
    @conversation = message.conversation
    @contact = @conversation.contact
    @address = @contact.email.to_s
    @limit = limit
    @single_recipient = single_recipient?(to, cc, bcc)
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

    return false if message.forwarded?

    delivery = attributes['email_delivery_recipients']
    return single_recipient?(delivery['to'], delivery['cc'], delivery['bcc']) if delivery

    to = attributes['to_emails'].presence || legacy_default_recipient(message)
    single_recipient?(to, attributes['cc_emails'], attributes['bcc_emails'])
  end

  def legacy_default_recipient(message)
    # Older sends omitted To when using the contact's address. Only infer it
    # when the contact and inbox association still match as of that send.
    contact_inbox = @conversation.contact_inbox
    return if [@contact.updated_at, contact_inbox.updated_at].max > message.created_at

    contact_inbox.source_id
  end

  def single_recipient?(to, cc, bcc)
    recipient?(to) && Array(cc).compact_blank.empty? && Array(bcc).compact_blank.empty?
  end

  def recipient?(addresses)
    addresses = Array(addresses)
    @address.present? && addresses.one? && @address.casecmp?(addresses.first.to_s)
  end
end
