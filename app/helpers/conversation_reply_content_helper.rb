module ConversationReplyContentHelper
  def email_reply_body(message)
    return incoming_reply_body(message) if message.incoming?

    html = message.content_attributes.dig('email', 'html_content', 'reply').presence
    return outgoing_reply_without_html(message) unless html
    return html if message.forwarded? || message.email_quoted_thread.blank?

    markdown = message.content_attributes.dig('email', 'text_content', 'reply')
    if markdown.present? && render_reply_markdown(markdown) == html
      return render_reply_markdown(message.content_without_email_quoted_thread(markdown))
    end

    # Custom HTML may carry formatting unavailable in the stored Markdown.
    html
  end

  def conversation_bubble_html(html, recipient_message:)
    return html unless recipient_message

    fragment = Nokogiri::HTML5.fragment(html)
    links = fragment.css('a[href]')
    return html if links.empty?

    links.each { |link| link['style'] = [link['style'].presence, 'color: #C7D2FE'].compact.join('; ') }
    fragment.to_html
  end

  private

  def outgoing_reply_without_html(message)
    return render_reply_markdown(message.content_without_email_quoted_thread) if message.email_quoted_thread.present? && !message.forwarded?

    message.outgoing_content if message.content
  end

  def incoming_reply_body(message)
    email = message.content_attributes['email'] || {}
    text = email.dig('text_content', 'quoted') || email.dig('html_content', 'quoted') || EmailReplyTrimmer.trim(message.content.to_s)
    render_reply_markdown(text)
  end

  def render_reply_markdown(markdown)
    ChatwootMarkdownRenderer.new(markdown.to_s).render_message(hardbreaks: true)
  end
end
