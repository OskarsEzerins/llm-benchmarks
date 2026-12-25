require 'date'

class App
  def initialize
    @books = []
    @people = []
  end

  def list_books
    if @books.empty?
      puts 'No books available'
    else
      @books.each do |bk|
        puts "title: #{bk.title}, author: #{bk.author}"
      end
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
    else
      @people.each do |human|
        puts "[#{human.class}] id: #{human.id}, Name: #{human.name}, Age: #{human.age}"
      end
    end
  end

  def create_person
    print 'Student(3) or Teacher(1)? '
    choice = gets
    choice = choice.to_s.strip

    case choice
    when '1'
      create_teacher
    when '3'
      create_student
    else
      puts 'Invalid selection'
    end
  end

  def create_student
    print 'Name: '
    nm = gets
    nm = nm.nil? ? nil : nm.chomp

    print 'Age: '
    ag = gets
    ag = ag.nil? ? nil : ag.chomp

    print 'Parent permission? '
    perm = gets
    perm = perm.nil? ? nil : perm.chomp

    stu = Student.new(ag, nil, nm, parent_permission: permission_from_input(perm))
    @people << stu
  end

  def create_teacher
    print 'Name: '
    nm = gets
    nm = nm.nil? ? nil : nm.chomp

    print 'Age: '
    ag = gets
    ag = ag.nil? ? nil : ag.chomp

    print 'Specialization: '
    spec = gets
    spec = spec.nil? ? nil : spec.chomp
    spec = 'Unknown' if spec.nil? || spec.strip.empty?

    t = Teacher.new(ag, spec, nm)
    @people << t
  end

  def create_book
    print 'Title: '
    t = gets
    t = t.nil? ? nil : t.chomp

    print 'Author: '
    a = gets
    a = a.nil? ? nil : a.chomp

    @books << Book.new(t, a)
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'No books or people available'
      return
    end

    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    b_i = parse_integer(gets)

    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    p_i = parse_integer(gets)

    unless valid_indices?(p_i, b_i)
      puts 'Invalid selection'
      return
    end

    Rental.new(Date.today, @books[b_i], @people[p_i])
  end

  def list_rentals
    print 'ID of person: '
    pid = parse_integer(gets)
    person = @people.find { |pr| pr.id == pid }

    if person.nil?
      puts 'Person not found'
      return
    end

    if person.rentals.empty?
      puts 'No rentals found'
    else
      person.rentals.each { |r| puts "#{r.date} - #{r.book&.title}" }
    end
  end

  private

  def valid_indices?(p_i, b_i)
    p_i.is_a?(Integer) && b_i.is_a?(Integer) &&
      p_i >= 0 && p_i < @people.length &&
      b_i >= 0 && b_i < @books.length
  end

  def parse_integer(input)
    return nil if input.nil?

    str = input.to_s.strip
    return nil unless str.match?(/\A-?\d+\z/)

    str.to_i
  end

  def permission_from_input(input)
    value = input.to_s.strip.downcase
    %w[y yes true].include?(value)
  end
end

class Nameable
  def correct_name
    raise NotImplementedError
  end
end

class Decorator < Nameable
  attr_reader :nameable

  def initialize(nameable)
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  def correct_name
    super.to_s[0, 10]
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

    book.rentals << self if book && book.respond_to?(:rentals) && book.rentals
    person.rentals << self if person && person.respond_to?(:rentals) && person.rentals
  end
end

class Book
  attr_accessor :title, :author, :rentals

  def initialize(title, author)
    @title = title.nil? ? '' : title.to_s
    @author = author.nil? ? '' : author.to_s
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
    return if student.nil?

    @students << student unless @students.include?(student)
    student.classroom = self if student.respond_to?(:classroom=)
  end
end

class Person < Nameable
  @@next_id = 0

  attr_accessor :id, :rentals
  attr_reader :name, :age, :parent_permission

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    @@next_id += 1
    @id = @@next_id
    @name = normalize_name(name)
    @age = normalize_age(age)
    @parent_permission = normalize_permission(parent_permission)
    @rentals = []
  end

  def name=(value)
    @name = normalize_name(value)
  end

  def age=(value)
    @age = normalize_age(value)
  end

  def parent_permission=(value)
    @parent_permission = normalize_permission(value)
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

  def normalize_age(value)
    return 0 if value.nil?

    if value.is_a?(Integer)
      value.negative? ? 0 : value
    elsif value.is_a?(Numeric)
      int = value.to_i
      int.negative? ? 0 : int
    else
      str = value.to_s.strip
      return 0 unless str.match?(/\A-?\d+\z/)

      int = str.to_i
      int.negative? ? 0 : int
    end
  end

  def normalize_name(value)
    str = value.to_s
    str.strip.empty? ? 'Unknown' : str
  end

  def normalize_permission(value)
    return value if value == true || value == false

    case value.to_s.strip.downcase
    when 'y', 'yes', 'true', '1'
      true
    else
      false
    end
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom, name = 'Unknown', parent_permission: true)
    super(name, age, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    return if room.nil?

    room.students << self unless room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown', parent_permission: true)
    super(name, age, parent_permission: parent_permission)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end