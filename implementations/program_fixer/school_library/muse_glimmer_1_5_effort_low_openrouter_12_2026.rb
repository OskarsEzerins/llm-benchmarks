require 'date'

class App
  attr_reader :books, :people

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
    print 'Student(2) or Teacher(1)? '
    input = gets
    return if input.nil?

    choice = input.strip
    case choice
    when '1'
      create_teacher
    when '2', '3'
      create_student
    else
      puts 'Invalid selection'
      nil
    end
  end

  def create_student
    print 'Name: '
    name_input = gets
    name = name_input ? name_input.strip : ''
    name = 'Unknown' if name.nil? || name.empty?

    print 'Age: '
    age_input = gets
    age = parse_age(age_input)

    perm = nil
    loop do
      print 'Parent permission? '
      perm_input = gets
      break if perm_input.nil?

      response = perm_input.strip.upcase
      if response == 'Y' || response == 'YES'
        perm = true
        break
      elsif response == 'N' || response == 'NO'
        perm = false
        break
      else
        puts 'Invalid response. Please enter Y or N.'
      end
    end
    perm = false if perm.nil?

    stu = Student.new(age, nil, name, parent_permission: perm)
    @people << stu
    stu
  end

  def create_teacher
    print 'Name: '
    name_input = gets
    name = name_input ? name_input.strip : ''
    name = 'Unknown' if name.nil? || name.empty?

    print 'Age: '
    age_input = gets
    age = parse_age(age_input)

    print 'Specialization: '
    spec_input = gets
    specialization = spec_input ? spec_input.strip : ''
    specialization = 'Unknown' if specialization.nil? || specialization.empty?

    t = Teacher.new(age, specialization, name)
    @people << t
    t
  end

  def create_book
    print 'Title: '
    title_input = gets
    title = title_input ? title_input.strip : ''
    title = 'Unknown' if title.nil? || title.empty?

    print 'Author: '
    author_input = gets
    author = author_input ? author_input.strip : ''
    author = 'Unknown' if author.nil? || author.empty?

    book = Book.new(title, author)
    @books << book
    book
  end

  def create_rental
    return if @books.nil? || @books.empty? || @people.nil? || @people.empty?

    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    book_input = gets
    return if book_input.nil?

    bi = book_input.strip.to_i

    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    person_input = gets
    return if person_input.nil?

    pi = person_input.strip.to_i

    return nil unless valid_indices?(pi, bi)

    Rental.new(Date.today.to_s, @books[bi], @people[pi])
  end

  def list_rentals
    print 'ID of person: '
    pid_input = gets
    return if pid_input.nil?

    pid = pid_input.strip.to_i
    p_obj = @people.find { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'No rentals found'
      return
    end
    if p_obj.rentals.nil? || p_obj.rentals.empty?
      puts 'No rentals found'
      return
    end
    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def parse_age(input)
    return 0 if input.nil?

    stripped = input.strip
    return 0 unless stripped.match?(/\A-?\d+\z/)

    age = stripped.to_i
    age.negative? ? 0 : age
  rescue StandardError
    0
  end

  def valid_indices?(p_i, b_i)
    return false if p_i.nil? || b_i.nil?
    return false if @people.nil? || @books.nil?

    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.length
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

class TrimmerDecorator < Decorator
  def correct_name
    super[0, 10].to_s
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    name = super.to_s
    return name if name.empty?

    name[0].upcase + name[1..-1].to_s
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    book.rentals << self if book && book.rentals.is_a?(Array) && !book.rentals.include?(self)
    person.rentals << self if person && person.rentals.is_a?(Array) && !person.rentals.include?(self)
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
    stud.classroom = self if stud.respond_to?(:classroom=)
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    @id = rand(1000) + 1
    @name = (name.nil? || name.to_s.empty?) ? 'Unknown' : name.to_s
    @age = age.to_i
    @age = 0 if @age.negative?
    @parent_permission = parent_permission == true
    @rentals = []
  end

  def can_use_services?
    of_age? || @parent_permission
  end

  def correct_name
    @name.to_s
  end

  def add_rental(book, date)
    Rental.new(date, book, self)
  end

  private

  def of_age?
    @age.to_i >= 18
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
    return if room.nil?

    room.students << self unless room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown')
    super(name, age)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end