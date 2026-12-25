require 'date'

class App
  attr_accessor :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    if @books.nil? || @books.empty?
      puts 'No books available'
      return
    end
    @books.each do |bk|
      puts "title: #{bk.title}, author: #{bk.author}"
    end
  end

  def list_people
    if @people.nil? || @people.empty?
      puts 'No one has registered'
      return
    end
    @people.each do |human|
      puts "[#{human.class}] id: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Student(1) or Teacher(2)? '
    choice = gets&.chomp&.strip
    case choice
    when '1', '3'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid choice. Please select 1 for Student or 2 for Teacher.'
      nil
    end
  end

  def create_student
    print 'Name: '
    nm = read_name_input
    print 'Age: '
    ag = parse_age_input(gets)
    print 'Parent permission? (Y/N) '
    perm = parse_parent_permission(gets)
    stu = Student.new(ag, nil, nm, parent_permission: perm)
    @people << stu
    stu
  end

  def create_teacher
    print 'Name: '
    nm = read_name_input
    print 'Age: '
    ag = parse_age_input(gets)
    print 'Specialization: '
    spec_raw = gets&.chomp&.strip
    spec = spec_raw.nil? || spec_raw.empty? ? '' : spec_raw
    t = Teacher.new(ag, spec, nm)
    @people << t
    t
  end

  def create_book
    print 'Title: '
    t_raw = gets&.chomp&.strip
    t = t_raw.nil? || t_raw.empty? ? '' : t_raw
    print 'Author: '
    a_raw = gets&.chomp&.strip
    a = a_raw.nil? || a_raw.empty? ? '' : a_raw
    book = Book.new(t, a)
    @books << book
    book
  end

  def create_rental
    if @books.nil? || @books.empty?
      puts 'No books available'
      return nil
    end
    if @people.nil? || @people.empty?
      puts 'No people available'
      return nil
    end
    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi = parse_index_input(gets)
    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = parse_index_input(gets)
    unless valid_indices?(pi, bi)
      puts 'Invalid selection'
      return nil
    end
    Rental.new(Date.today, @books[bi], @people[pi])
  end

  def list_rentals
    print 'ID of person: '
    pid_raw = gets&.chomp&.strip
    if pid_raw.nil? || pid_raw.empty?
      puts 'Person not found'
      return
    end
    p_obj = @people.detect { |pr| pr.id.to_s == pid_raw }
    unless p_obj
      puts 'Person not found'
      return
    end
    if p_obj.rentals.nil? || p_obj.rentals.empty?
      puts 'No rentals for this person'
      return
    end
    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  def display_menu
    puts 'Please select an option:'
    puts '1 - List all books'
    puts '2 - List all people'
    puts '3 - Create a person'
    puts '4 - Create a book'
    puts '5 - Create a rental'
    puts '6 - List rentals for a person'
    puts '0 - Quit'
  end

  def run
    loop do
      display_menu
      choice = gets&.chomp&.strip
      break if choice.nil? || choice == '0'

      case choice
      when '1' then list_books
      when '2' then list_people
      when '3' then create_person
      when '4' then create_book
      when '5' then create_rental
      when '6' then list_rentals
      else puts 'Invalid option. Please try again.'
      end
    end
  end

  alias_method :main, :run
  alias_method :start, :run

  private

  def valid_indices?(p_i, b_i)
    !@people.nil? && !@books.nil? && p_i.is_a?(Integer) && b_i.is_a?(Integer) &&
      p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.length
  end

  def parse_age_input(raw)
    return 0 if raw.nil?

    s = raw.to_s.strip
    return 0 unless s.match?(/\A\d+\z/)

    s.to_i
  end

  def parse_index_input(raw)
    return -1 if raw.nil?

    s = raw.to_s.strip
    return -1 unless s.match?(/\A-?\d+\z/)

    s.to_i
  end

  def read_name_input
    raw = gets&.chomp&.strip
    return 'Unknown' if raw.nil? || raw.empty?

    raw
  end

  def parse_parent_permission(raw)
    return false if raw.nil?

    case raw.to_s.strip.upcase
    when 'Y', 'YES'
      true
    when 'N', 'NO'
      false
    else
      puts 'Invalid response. Please enter Y or N.'
      false
    end
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, 'Subclasses must implement correct_name'
  end
end

class Decorator < Nameable
  def initialize(nameable)
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

BaseDecorator = Decorator

class TrimmerDecorator < Decorator
  def correct_name
    name = super
    return '' if name.nil?

    name[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    name = super
    return '' if name.nil?

    name.capitalize
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    if book && book.respond_to?(:rentals) && book.rentals.is_a?(Array) && !book.rentals.include?(self)
      book.rentals << self
    end
    if person && person.respond_to?(:rentals) && person.rentals.is_a?(Array) && !person.rentals.include?(self)
      person.rentals << self
    end
  end
end

class Book
  attr_accessor :title, :author, :rentals

  def initialize(title, author)
    @title = title.nil? ? '' : title
    @author = author.nil? ? '' : author
    @rentals = []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
  end
end

class Classroom
  attr_accessor :label, :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(stud)
    return if stud.nil?

    @students << stud unless @students.include?(stud)
    stud.classroom = self if stud.respond_to?(:classroom=)
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    @id = rand(1..1000)
    @name = (name.nil? || name.to_s.strip.empty?) ? 'Unknown' : name
    @age = age.nil? ? 0 : age.to_i
    @age = 0 if @age < 0
    @parent_permission = normalize_parent_permission(parent_permission)
    @rentals = []
  end

  def can_use_services?
    of_age? || @parent_permission
  end

  def correct_name
    @name
  end

  def add_rental(book, date)
    Rental.new(date, book, self)
  end

  private

  def of_age?
    @age >= 18
  end

  def normalize_parent_permission(value)
    case value
    when true, 'Y', 'y', 'yes', 'Yes', 'YES', 'true', 'True', 'TRUE'
      true
    when false, nil, 'N', 'n', 'no', 'No', 'NO', 'false', 'False', 'FALSE', ''
      false
    else
      !!value
    end
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom, name, parent_permission: true)
    super(name, age, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    return if room.nil? || !room.respond_to?(:students) || !room.students.is_a?(Array)

    room.students << self unless room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name, parent_permission: true)
    super(name, age, parent_permission: true)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end