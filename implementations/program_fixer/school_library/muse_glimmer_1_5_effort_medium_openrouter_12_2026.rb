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
    loop do
      print 'Student(3) or Teacher(1)? '
      choice = gets
      return if choice.nil?

      choice = choice.chomp
      if choice == '1'
        create_teacher
        break
      elsif choice == '3'
        create_student
        break
      else
        puts 'Invalid selection'
      end
    end
  end

  def create_student
    name = prompt_for_name
    age = prompt_for_age
    permission = prompt_for_permission
    stu = Student.new(age, nil, name, parent_permission: permission)
    @people << stu
    stu
  end

  def create_teacher
    name = prompt_for_name
    age = prompt_for_age
    print 'Specialization: '
    spec_input = gets
    spec = spec_input ? spec_input.chomp : 'Unknown'
    spec = 'Unknown' if spec.nil? || spec.empty?
    t = Teacher.new(age, spec, name)
    @people << t
    t
  end

  def create_book
    print 'Title: '
    title_input = gets
    title = title_input ? title_input.chomp : 'Unknown'
    title = 'Unknown' if title.empty?
    print 'Author: '
    author_input = gets
    author = author_input ? author_input.chomp : 'Unknown'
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
      puts 'No people available'
      return nil
    end
    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi_input = gets
    return nil if bi_input.nil?

    bi = bi_input.chomp.to_i
    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi_input = gets
    return nil if pi_input.nil?

    pi = pi_input.chomp.to_i
    unless valid_indices?(pi, bi)
      puts 'Invalid selection'
      return nil
    end
    Rental.new(Date.today.to_s, @books[bi], @people[pi])
  end

  def list_rentals
    print 'ID of person: '
    pid_input = gets
    return if pid_input.nil?

    pid = pid_input.chomp.to_i
    p_obj = @people.find { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'Person not found'
      return
    end
    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def valid_indices?(p_i, b_i)
    p_i >= 0 && b_i >= 0 && p_i < @people.length && b_i < @books.length
  end

  def prompt_for_name
    loop do
      print 'Name: '
      input = gets
      return 'Unknown' if input.nil?

      name = input.chomp
      return name if !name.nil? && !name.empty?

      puts 'Invalid name'
    end
  end

  def prompt_for_age
    loop do
      print 'Age: '
      input = gets
      return 0 if input.nil?

      value = input.chomp
      if value.match?(/\A\d+\z/)
        return value.to_i
      end
      puts 'Invalid age'
    end
  end

  def prompt_for_permission
    loop do
      print 'Parent permission? '
      input = gets
      return false if input.nil?

      answer = input.chomp.downcase
      return true if answer == 'y'
      return false if answer == 'n'

      puts 'Please answer Y or N'
    end
  end
end

class Nameable
  def correct_name
    raise NotImplementedError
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
    name = super
    return '' if name.nil?

    name.to_s[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    name = super
    return '' if name.nil?

    name.to_s.capitalize
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    book.rentals << self if book && book.rentals
    person.rentals << self if person && person.rentals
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

  def add_student(stud)
    return if stud.nil?

    @students << stud unless @students.include?(stud)
    stud.classroom = self
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals
  attr_reader :parent_permission

  def initialize(age, name, parent_permission: true)
    if age.is_a?(String) && name.is_a?(Integer)
      age, name = name, age
    end
    @id = rand(1000)
    @name = name.nil? ? 'Unknown' : name.to_s
    @age = age.is_a?(Integer) ? age : age.to_i
    @parent_permission = !!parent_permission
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
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom, name, parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom unless classroom.nil?
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    return if room.nil?

    @classroom = room
    room.students << self unless room.students.include?(self)
  end

  def assign_classroom(room)
    self.classroom = room
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name)
    super(age, name)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end