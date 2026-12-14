class PrereleaseNotes
  HEADING_TEXT = "what this does and why"
  SECTION_HEADING = /\A(#+)[ \t]+#{HEADING_TEXT}[ \t]*\z/i
  ANY_HEADING = /\A(#+)[ \t]+\S/

  def initialize(body:, title:, pull_request_url:)
    @body = body
    @title = title
    @pull_request_url = pull_request_url
  end

  def render
    section = read_section
    if section.present?
      summary = section
    else
      summary = read_title
    end
    url = read_url
    if summary.present?
      "#{summary}\n\n#{url}"
    else
      url
    end
  end

  private
    def read_section
      lines = read_lines
      heading_index = nil
      heading_level = nil
      lines.each_with_index do |line, index|
        level = read_section_level(line)
        if level.nil?
          next
        end

        heading_index = index
        heading_level = level
        break
      end
      if heading_index.nil?
        return ""
      end

      body_text = collect_section(lines, heading_index, heading_level)
      stripped_body = body_text.strip
      if stripped_body.blank?
        return ""
      end

      heading_line = lines[heading_index]
      "#{heading_line}\n\n#{stripped_body}"
    end

    def collect_section(lines, heading_index, heading_level)
      collected = []
      start_index = heading_index + 1
      rest = lines[start_index..]
      if rest.nil?
        return ""
      end

      rest.each do |line|
        level = read_any_level(line)
        if level.nil?
          collected << line
        elsif level <= heading_level
          break
        else
          collected << line
        end
      end
      collected.join("\n")
    end

    def read_section_level(line)
      match = SECTION_HEADING.match(line)
      if match.nil?
        nil
      else
        marks = match[1]
        marks.length
      end
    end

    def read_any_level(line)
      match = ANY_HEADING.match(line)
      if match.nil?
        nil
      else
        marks = match[1]
        marks.length
      end
    end

    def read_lines
      text = @body.to_s
      unix_text = text.gsub("\r\n", "\n")
      unix_text.split("\n")
    end

    def read_title
      text = @title.to_s
      text.strip
    end

    def read_url
      text = @pull_request_url.to_s
      text.strip
    end
end
