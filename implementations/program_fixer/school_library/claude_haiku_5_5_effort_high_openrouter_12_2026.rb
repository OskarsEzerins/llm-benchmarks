require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} must implement correct_name"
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

class TrimmerDecorator < Decorator
  def correct_name
    @nameable.correct_name[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    @nameable.correct_name.capitalize
  end
end

class Rental
  attr_reader :date, :book, :person

  def initialize(date, book, person)
    @date   = date
    @book   = book
    @person = person
    book.rentals << self
    person.rentals << self
  end
end

class Book
  attr_reader :title, :author, :rentals

  def initialize(title, author)
    @title   = title
    @author  = author
    @rentals = []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
  end
end

class Classroom
  attr_accessor :label, :students

  def initialize(label)
    @label    = label
    @students = []
  end

  def add_student(stud)
    @students << stud unless @students.include?(stud)
    stud.assign_classroom(self)
  end
end

class Person < Nameable
  @@next_id = 0

  attr_accessor :name, :age
  attr_reader :id, :rentals, :parent_permission

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    @@next_id += 1
    @id                = @@next_id
    @name              = normalize_name(name)
    @age               = normalize_age(age)
    @parent_permission = normalize_permission(parent_permission)
    @rentals           = []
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

  def normalize_name(value)
    name = value.to_s.strip
    name.empty? ? 'Unknown' : name
  end

  def normalize_age(value)
    return value if value.is_a?(Integer) && value >= 0

    parsed = begin
      Integer(value.to_s.strip, 10)
    rescue ArgumentError, TypeError
      nil
    end
    parsed && parsed >= 0 ? parsed : 0
  end

  def normalize_permission(value)
    case value
    when true, false
      value
    when String
      %w[y yes true].include?(value.strip.downcase)
    else
      false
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

  def assign_classroom(room)
    self.classroom = room
  end

  def classroom=(room)
    return if room.nil?

    @classroom = room
    room.students << self unless room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name)
    super(name, age)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end

class App
  def initialize
    @books  = []
    @people = []
  end

  def list_books
    if @books.empty?
      puts 'No books available'
      return
    end

    @books.each do |bk|
      puts "title: #{bk.title}, author: #{bk.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end

    @people.each do |human|
      puts "[#{human.class}] id: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Student(1) or Teacher(2)? '
    choice = gets.to_s.strip

    case choice
    when '1' then create_student
    when '2' then create_teacher
    else
      puts 'Invalid selection. Please choose 1 or 2.'
      nil
    end
  end

  def create_student
    print 'Name: '
    name = gets.to_s.strip

    print 'Age: '
    age = parse_integer(gets)
    if age.nil? || age.negative?
      puts 'Invalid age. Student not created.'
      return nil
    end

    print 'Parent permission? (Y/N): '
    response = gets.to_s.strip.upcase
    unless %w[Y N].include?(response)
      puts 'Invalid response, parent permission set to N.'
    end

    student = Student.new(age, nil, name, parent_permission: response == 'Y')
    @people << student
    student
  end

  def create_teacher
    print 'Name: '
    name = gets.to_s.strip

    print 'Age: '
    age = parse_integer(gets)
    if age.nil? || age.negative?
      puts 'Invalid age. Teacher not created.'
      return nil
    end

    print 'Specialization: '
    specialization = gets.to_s.strip

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    teacher
  end

  def create_book
    print 'Title: '
    title = gets.to_s.strip
    title = 'Unknown' if title.empty?

    print 'Author: '
    author = gets.to_s.strip
    author = 'Unknown' if author.empty?

    book = Book.new(title, author)
    @books << book
    book
  end

  def create_rental
    if @books.empty?
      puts 'No books available'
      return nil
    end

    if @people.empty?
      puts 'No one has registered'
      return nil
    end

    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    book_index = parse_integer(gets)

    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    person_index = parse_integer(gets)

    unless valid_indices?(person_index, book_index)
      puts 'Invalid selection'
      return nil
    end

    Rental.new(Date.today.to_s, @books[book_index], @people[person_index])
  end

  def list_rentals
    print 'ID of person: '
    pid = parse_integer(gets)

    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'Person not found'
      return
    end

    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  def run
    loop do
      puts "\n1 - List books"
      puts '2 - List people'
      puts '3 - Create person'
      puts '4 - Create book'
      puts '5 - Create rental'
      puts '6 - List rentals by person ID'
      puts '0 - Quit'
      print 'Choose an option: '

      case gets.to_s.strip
      when '1' then list_books
      when '2' then list_people
      when '3' then create_person
      when '4' then create_book
      when '5' then create_rental
      when '6' then list_rentals
      when '0', '' then break
      else puts 'Invalid option'
      end
    end
  end

  private

  def valid_indices?(p_i, b_i)
    valid_index?(p_i, @people) && valid_index?(b_i, @books)
  end

  def valid_index?(index, collection)
    index.is_a?(Integer) && index >= 0 && index < collection.length
  end

  def parse_integer(input)
    Integer(input.to_s.strip, 10)
  rescue ArgumentError, TypeError
    nil
  end
end

App.new.run if __FILE__ == $PROGRAM_NAME