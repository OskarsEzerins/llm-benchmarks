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
    print 'Student (1) or Teacher (2)? '
    choice = gets&.chomp.to_s.strip
    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid option'
    end
  end

  def create_student
    print 'Name: '
    nm = gets&.chomp
    print 'Age: '
    ag = parse_age(gets&.chomp)
    print 'Parent permission? [Y/N]: '
    perm = parse_permission(gets&.chomp)

    stu = Student.new(ag, nil, nm, parent_permission: perm)
    @people << stu
  end

  def create_teacher
    print 'Name: '
    nm = gets&.chomp
    print 'Age: '
    ag = parse_age(gets&.chomp)
    print 'Specialization: '
    spec_input = gets&.chomp
    spec = spec_input.nil? || spec_input.strip.empty? ? 'General' : spec_input

    t = Teacher.new(ag, spec, nm)
    @people << t
  end

  def create_book
    print 'Title: '
    t = gets&.chomp
    print 'Author: '
    a = gets&.chomp
    @books << Book.new(t, a)
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'No books or people available'
      return
    end

    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi = parse_index(gets&.chomp)

    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = parse_index(gets&.chomp)

    unless valid_indices?(pi, bi)
      puts 'Invalid book or person selection'
      return
    end

    Rental.new(Date.today, @books[bi], @people[pi])
  end

  def list_rentals
    print 'ID of person: '
    pid = parse_index(gets&.chomp)
    p_obj = @people.detect { |pr| pr.id == pid }

    if p_obj.nil?
      puts 'Person not found'
      return
    end

    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def parse_age(input)
    parsed = Integer(input.to_s.strip, 10)
    parsed >= 0 ? parsed : 0
  rescue ArgumentError, TypeError
    0
  end

  def parse_permission(input)
    %w[y yes true].include?(input.to_s.strip.downcase)
  end

  def parse_index(input)
    Integer(input.to_s.strip, 10)
  rescue ArgumentError, TypeError
    -1
  end

  def valid_indices?(p_i, b_i)
    p_i.is_a?(Integer) && b_i.is_a?(Integer) &&
      p_i >= 0 && p_i < @people.length &&
      b_i >= 0 && b_i < @books.size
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
    super.to_s[0..9]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    @nameable.correct_name.to_s.capitalize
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
  attr_accessor :title, :author
  attr_reader :rentals

  def initialize(title, author)
    @title = title.nil? || title.to_s.strip.empty? ? 'Unknown' : title.to_s
    @author = author.nil? || author.to_s.strip.empty? ? 'Unknown' : author.to_s
    @rentals = []
  end

  def rentals=(value)
    @rentals = value.is_a?(Array) ? value : []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
  end
end

class Classroom
  attr_accessor :label
  attr_reader :students

  def initialize(label)
    @label = label
    @students = []
  end

  def students=(value)
    @students = value.is_a?(Array) ? value : []
  end

  def add_student(stud)
    @students << stud unless @students.include?(stud)
    stud.classroom = self
  end
end

class Person < Nameable
  attr_reader :id, :name, :age, :parent_permission, :rentals

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    super()
    @id = Random.rand(1..10_000)
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def id=(value)
    parsed = Integer(value)
    @id = parsed
  rescue ArgumentError, TypeError
    @id
  end

  def name=(value)
    str = value.to_s
    @name = str.strip.empty? ? 'Unknown' : str
  end

  def age=(value)
    parsed = Integer(value)
    @age = parsed >= 0 ? parsed : 0
  rescue ArgumentError, TypeError
    @age = 0
  end

  def parent_permission=(value)
    @parent_permission = case value
                         when true, false then value
                         when String then %w[y yes true].include?(value.strip.downcase)
                         else false
                         end
  end

  def rentals=(value)
    @rentals = value.is_a?(Array) ? value : []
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
    @classroom&.students&.delete(self) if @classroom && @classroom != room
    @classroom = room
    room.students << self if room && !room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end