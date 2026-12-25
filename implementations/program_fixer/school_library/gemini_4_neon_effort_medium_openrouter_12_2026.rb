require 'date'

class App
  attr_accessor :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    if @books.empty?
      puts 'No books available'
      return
    end
    @books.each do |book|
      puts "Title: #{book.title}, Author: #{book.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end
    @people.each do |person|
      puts "[#{person.class}] ID: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    print 'Do you want to create a student (1) or a teacher (2)? [Input the number]: '
    choice = gets&.chomp&.strip
    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid choice. Please select 1 for Student or 2 for Teacher.'
    end
  end

  def create_student
    print 'Name: '
    name = sanitize_name(gets&.chomp&.strip)
    print 'Age: '
    age = sanitize_age(gets&.chomp&.strip)
    print 'Has parent permission? [Y/N]: '
    perm = sanitize_permission(gets&.chomp&.strip)
    student = Student.new(age, nil, name, parent_permission: perm)
    @people << student
  end

  def create_teacher
    print 'Name: '
    name = sanitize_name(gets&.chomp&.strip)
    print 'Age: '
    age = sanitize_age(gets&.chomp&.strip)
    print 'Specialization: '
    specialization = gets&.chomp&.strip
    specialization = 'Unknown' if specialization.nil? || specialization.empty?
    teacher = Teacher.new(age, specialization, name)
    @people << teacher
  end

  def create_book
    print 'Title: '
    title = gets&.chomp&.strip
    title = 'Unknown' if title.nil? || title.empty?
    print 'Author: '
    author = gets&.chomp&.strip
    author = 'Unknown' if author.nil? || author.empty?
    @books << Book.new(title, author)
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'No books or people available to create a rental.'
      return
    end

    puts 'Select a book from the following list by number:'
    @books.each_with_index { |book, idx| puts "#{idx}: Title: #{book.title}, Author: #{book.author}" }
    book_input = gets&.chomp&.strip

    puts 'Select a person from the following list by number:'
    @people.each_with_index { |person, idx| puts "#{idx}: [#{person.class}] Name: #{person.name}, ID: #{person.id}, Age: #{person.age}" }
    person_input = gets&.chomp&.strip

    unless book_input&.match?(/\A\d+\z/) && person_input&.match?(/\A\d+\z/)
      puts 'Invalid selection.'
      return
    end

    book_index = book_input.to_i
    person_index = person_input.to_i

    unless valid_indices?(person_index, book_index)
      puts 'Selection out of bounds.'
      return
    end

    Rental.new(Date.today.to_s, @books[book_index], @people[person_index])
  end

  def list_rentals
    print 'ID of person: '
    pid_input = gets&.chomp&.strip
    unless pid_input&.match?(/\A\d+\z/)
      puts 'Invalid ID.'
      return
    end

    pid = pid_input.to_i
    person = @people.detect { |pr| pr.id == pid }
    if person.nil?
      puts 'Person not found.'
      return
    end

    if person.rentals.empty?
      puts 'No rentals found for this person.'
      return
    end

    person.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def valid_indices?(person_index, book_index)
    person_index.is_a?(Integer) && book_index.is_a?(Integer) &&
      person_index >= 0 && person_index < @people.length &&
      book_index >= 0 && book_index < @books.length
  end

  def sanitize_name(name)
    name.nil? || name.empty? ? 'Unknown' : name
  end

  def sanitize_age(age_input)
    return 0 unless age_input&.match?(/\A\d+\z/)

    age_input.to_i
  end

  def sanitize_permission(perm_input)
    case perm_input&.upcase
    when 'Y'
      true
    when 'N'
      false
    else
      puts 'Invalid parent permission input. Defaulting to false.'
      false
    end
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} has not implemented method '#{__method__}'"
  end
end

class Decorator < Nameable
  attr_accessor :nameable

  def initialize(nameable)
    super()
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  def correct_name
    name = super.to_s
    name.length > 10 ? name[0, 10] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.to_s.capitalize
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    @book.rentals << self if @book && !@book.rentals.include?(self)
    @person.rentals << self if @person && !@person.rentals.include?(self)
  end
end

class Book
  attr_accessor :title, :author, :rentals

  def initialize(title, author)
    @title = title
    @author = author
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

  def add_student(student)
    @students << student unless @students.include?(student)
    student.classroom = self unless student.classroom == self
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    super()
    @id = rand(1..1000)
    @name = name.nil? || name.to_s.strip.empty? ? 'Unknown' : name.to_s
    @age = parse_age(age)
    @parent_permission = parse_permission(parent_permission)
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

  def parse_age(age)
    parsed = if age.is_a?(Numeric)
               age.to_i
             elsif age.to_s.strip.match?(/\A-?\d+\z/)
               age.to_i
             else
               0
             end
    parsed.negative? ? 0 : parsed
  end

  def parse_permission(permission)
    case permission
    when true, false
      permission
    when String
      %w[y yes true].include?(permission.strip.downcase)
    else
      !permission.nil? && !!permission
    end
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age = 0, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    room.students << self if room && !room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age = 0, specialization = 'Unknown', name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end