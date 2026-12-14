module ConversationReplyMailerContent
  private

  def prepare_conversation_email_content
    if @message
      @messages = Messages::EmailReplyHistory.new(
        @message, limit: ConversationReplyMailer::SUMMARY_MESSAGE_LIMIT, **@options.slice(:to, :cc, :bcc)
      ).messages
      process_attachments_as_files_for_email_reply if @message.attachments.present?
    end

    @timestamp_formatter = Messages::EmailTimestampFormatter.new(contact: @contact, inbox_timezone: @inbox.timezone)
    prepare_sender_avatars
  end

  def prepare_sender_avatars
    @sender_avatar_urls = @messages.index_with do |message|
      sender = message.sender unless action_name != 'reply_with_summary' && @inbox.professional? && !message.incoming?
      avatar_url_for(sender)
    end
  end

  def avatar_url_for(sender)
    blob = sender.try(:avatar)&.blob
    return fallback_avatar_url unless blob

    @avatar_urls_by_blob ||= {}
    @avatar_urls_by_blob[blob.id] ||= begin
      image = avatar_image(blob)
      image ? attach_avatar(**image) : fallback_avatar_url
    end
  end

  def avatar_image(blob)
    if blob.byte_size <= 64.kilobytes && %w[image/jpeg image/png image/gif].include?(blob.content_type)
      return { mime_type: blob.content_type, content: blob.download, extension: blob.content_type.delete_prefix('image/') }
    end

    return unless blob.variable?

    variant = blob.variant(resize_to_fill: [48, 48], format: :png)
    content = variant.processed.download
    { mime_type: 'image/png', content: content, extension: 'png' } if content.present?
  rescue StandardError, LoadError => e
    # Avatar failures should never block delivery of a reply.
    Rails.logger.warn("Unable to embed conversation email avatar (#{e.class})")
    nil
  end

  def fallback_avatar_url
    @fallback_avatar_url ||= attach_avatar(
      mime_type: 'image/png',
      content: Rails.public_path.join('integrations/slack/contact_avatar.png').binread,
      extension: 'png'
    )
  end

  def attach_avatar(mime_type:, content:, extension:)
    filename = "coliving-avatar-#{SecureRandom.hex(8)}.#{extension}"
    attachments.inline[filename] = { mime_type: mime_type, content: content }
    attachments[filename].url
  end
end
