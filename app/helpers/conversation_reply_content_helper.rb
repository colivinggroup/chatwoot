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
    fragment = Nokogiri::HTML5.fragment(html)
    inline_bubble_paragraph_spacing(fragment)

    links = recipient_message ? fragment.css('a[href]') : []
    links.each { |link| link['style'] = [link['style'].presence, 'color: #C7D2FE'].compact.join('; ') }

    fragment.to_html
  end

  def same_conversation_sender?(previous_message, message)
    previous_message && message.sender_id.present? && previous_message.incoming? == message.incoming? &&
      previous_message.sender_type == message.sender_type && previous_message.sender_id == message.sender_id
  end

  private

  def inline_bubble_paragraph_spacing(fragment)
    # Keep the spacing when an email client drops the layout's stylesheet.
    last_content = fragment.children.reverse.find { |node| !node.comment? && node.to_s.present? }
    fragment.element_children.select { |element| element.name == 'p' }.each do |paragraph|
      next if paragraph['style'].to_s.match?(/(?:\A|;)\s*margin(?:-[\w-]+)?\s*:/i)

      margin = paragraph == last_content ? 'margin: 0' : 'margin: 0 0 10px'
      paragraph['style'] = [margin, paragraph['style'].presence].compact.join('; ')
    end
  end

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
