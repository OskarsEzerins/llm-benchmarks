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
    choice = gets&.strip
    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid selection'
    end
  end

  def create_student
    print 'Name: '
    nm = gets&.chomp
    print 'Age: '
    ag = gets&.chomp
    print 'Parent permission? '
    perm = gets&.chomp
    has_permission = %w[Y YES].include?(perm.to_s.strip.upcase)
    stu = Student.new(ag, nil, nm, parent_permission: has_permission)
    @people << stu
  end

  def create_teacher
    print 'Name: '
    nm = gets&.chomp
    print 'Age: '
    ag = gets&.chomp
    print 'Specialization: '
    spec = gets&.chomp
    t = Teacher.new(ag, spec, nm)
    @people.push(t)
  end

  def create_book
    print 'Title: '
    t = gets&.chomp.to_s
    print 'Author: '
    a = gets&.chomp.to_s
    @books << Book.new(t, a)
  end

  def create_rental
    return puts 'No books or people available' if @books.empty? || @people.empty?

    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi = parse_index(gets)
    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = parse_index(gets)
    return puts 'Invalid selection' unless valid_indices?(pi, bi)

    Rental.new(Date.today, @books[bi], @people[pi])
  end

  def list_rentals
    print 'ID of person: '
    input = gets
    pid = input.nil? ? nil : Integer(input.to_s.strip, 10, exception: false)
    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil? || p_obj.rentals.empty?
      puts 'No rentals found'
      return
    end

    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def parse_index(input)
    return nil if input.nil?

    Integer(input.to_s.strip, 10, exception: false)
  end

  def valid_indices?(p_i, b_i)
    return false if p_i.nil? || b_i.nil?

    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.size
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
    @nameable&.correct_name.to_s
  end
end

class TrimmerDecorator < Decorator
  def correct_name
    super[0..9]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.capitalize
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    book.rentals << self if book && !book.rentals.include?(self)
    person.rentals << self if person && !person.rentals.include?(self)
  end
end

class Book
  attr_accessor :title, :author, :rentals

  def initialize(title, author)
    @title = title || ''
    @author = author || ''
    @rentals = []
  end

  def add_rental(person, date)
    if date.is_a?(Person) && !person.is_a?(Person)
      Rental.new(person, self, date)
    else
      Rental.new(date, self, person)
    end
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
    stud.classroom = self
  end
end

class Person < Nameable
  attr_reader :id, :name, :age, :parent_permission
  attr_accessor :rentals

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    super()
    @id = rand(1..1000)
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def id=(value)
    parsed = value.is_a?(Integer) ? value : Integer(value.to_s.strip, 10, exception: false)
    @id = parsed if parsed
  end

  def name=(value)
    @name = value.nil? || value.to_s.strip.empty? ? 'Unknown' : value.to_s
  end

  def age=(value)
    @age = sanitize_age(value)
  end

  def parent_permission=(value)
    @parent_permission = sanitize_permission(value)
  end

  def can_use_services?
    of_age? || @parent_permission
  end

  def correct_name
    @name
  end

  def add_rental(book, date)
    if date.is_a?(Book) && !book.is_a?(Book)
      Rental.new(book, date, self)
    else
      Rental.new(date, book, self)
    end
  end

  private

  def of_age?
    @age >= 18
  end

  def sanitize_age(value)
    parsed = if value.is_a?(Integer)
               value
             elsif value.is_a?(Numeric)
               value.to_i
             else
               Integer(value.to_s.strip, 10, exception: false)
             end
    parsed && parsed >= 0 ? parsed : 0
  end

  def sanitize_permission(value)
    return value if value == true || value == false
    return false if value.nil?

    %w[Y YES TRUE].include?(value.to_s.strip.upcase)
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom.students.delete(self) if @classroom && @classroom != room
    @classroom = room
    room.students << self unless room.nil? || room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end